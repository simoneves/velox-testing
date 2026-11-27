# check=skip=SecretsUsedInArgOrEnv
ARG BASE_IMAGE=presto/prestissimo-dependency:centos9
FROM ${BASE_IMAGE}

RUN rpm --import https://developer.download.nvidia.com/compute/cuda/repos/ubuntu1804/x86_64/7fa2af80.pub && \
    dnf config-manager --add-repo "https://developer.download.nvidia.com/devtools/repos/rhel$(source /etc/os-release; echo ${VERSION_ID%%.*})/$(rpm --eval '%{_arch}' | sed s/aarch/arm/)/" && \
    dnf install -y nsight-systems-cli-2026.3.1 numactl

ARG GPU=ON
ARG BUILD_TYPE=release
ARG BUILD_BASE_DIR=/presto_native_${BUILD_TYPE}_gpu_${GPU}_build
ARG NUM_THREADS=12
ARG EXTRA_CMAKE_FLAGS="\
    -DPRESTO_ENABLE_TESTING=OFF \
    -DPRESTO_ENABLE_PARQUET=ON \
    -DPRESTO_ENABLE_S3=ON \
    -DPRESTO_ENABLE_CUDF=${GPU} \
    -DVELOX_BUILD_TESTING=OFF \
    -DPRESTO_STATS_REPORTER_TYPE=PROMETHEUS"
ARG CUDA_ARCHITECTURES="75;80;86;90;100;120"
# Build cuGeo's Velox adapter; Velox fetches cuGeo into _deps/cugeo-src
# (start_*_presto.sh --with-cugeo).
ARG WITH_CUGEO=OFF
# GitLab's SSH host key, for cloning cuGeo while it is private (see
# start_presto_helper.sh). Remove when cuGeo is public.
ARG CUGEO_KNOWN_HOSTS=""
ARG TARGETARCH
ARG ENABLE_SCCACHE=OFF
ARG SCCACHE_SERVER_LOG="sccache=info"
ARG SCCACHE_VERSION=latest
ARG SCCACHE_RECACHE
ARG SCCACHE_NO_CACHE
ARG SCCACHE_NO_DIST_COMPILE

# Override ARM_BUILD_TARGET to prevent get_cxx_flags() in Velox's
# setup-helper-functions.sh from reading the MIDR_EL1 register and emitting
# -mcpu=neoverse-v1. Build runners (Neoverse V1) and test runners (e.g. Neoverse N1)
# may differ; the fallback -march=armv8-a+crc+crypto is safe on all ARMv8-A hardware.
# Must be a non-empty value: the script uses ${ARM_BUILD_TARGET:-"local"}, so an
# empty string is treated the same as unset and falls back to "local".
ENV CC=/opt/rh/gcc-toolset-14/root/bin/gcc \
    CXX=/opt/rh/gcc-toolset-14/root/bin/g++ \
    ARM_BUILD_TARGET="generic" \
    CUDA_ARCHITECTURES=${CUDA_ARCHITECTURES} \
    EXTRA_CMAKE_FLAGS=${EXTRA_CMAKE_FLAGS} \
    NUM_THREADS=${NUM_THREADS} \
    ENABLE_SCCACHE="${ENABLE_SCCACHE}" \
    SCCACHE_VERSION="${SCCACHE_VERSION}" \
    SCCACHE_SERVER_LOG="${SCCACHE_SERVER_LOG}" \
    SCCACHE_ERROR_LOG=/tmp/sccache.log \
    SCCACHE_CACHE_SIZE=107374182400 \
    SCCACHE_BUCKET=rapids-sccache-devs \
    SCCACHE_REGION=us-east-2 \
    SCCACHE_S3_NO_CREDENTIALS=false \
    SCCACHE_S3_USE_SSL=true \
    SCCACHE_DIRECT=true \
    SCCACHE_IDLE_TIMEOUT=0 \
    SCCACHE_DIST_AUTH_TYPE=token \
    SCCACHE_DIST_REQUEST_TIMEOUT=7140 \
    SCCACHE_DIST_SCHEDULER_URL="https://${TARGETARCH}.linux.sccache.rapids.nvidia.com" \
    SCCACHE_DIST_MAX_RETRIES=10 \
    SCCACHE_DIST_FALLBACK_TO_LOCAL_COMPILE=true \
    SCCACHE_S3_USE_PREPROCESSOR_CACHE_MODE=true \
    SCCACHE_S3_KEY_PREFIX=velox-testing/object-cache \
    SCCACHE_S3_PREPROCESSOR_CACHE_KEY_PREFIX=velox-testing/preprocessor-cache

RUN mkdir /runtime-libraries

RUN \
    --mount=type=bind,source=presto/presto-native-execution,target=/presto_native_staging/presto \
    --mount=type=bind,source=velox,target=/presto_native_staging/presto/velox \
    --mount=type=cache,target=${BUILD_BASE_DIR} \
    --mount=type=cache,target=/root/.cache/sccache/preprocessor \
    --mount=type=cache,target=/root/.cache/sccache-dist-client \
    --mount=type=secret,id=github_token,env=SCCACHE_DIST_AUTH_TOKEN \
    --mount=type=secret,id=aws_credentials,target=/root/.aws/credentials \
    --mount=type=bind,source=velox-testing/scripts/sccache/sccache_setup.sh,target=/sccache_setup.sh,ro \
    # Mount cargo's registry cache, for cuGeo's Rust crates (WITH_CUGEO=ON)
    --mount=type=cache,target=/usr/local/cargo/registry \
    # Mount the SSH agent forwarded by --with-cugeo, for cloning cuGeo while it
    # is private. Remove when cuGeo is public.
    --mount=type=ssh \
<<EOF
set -euxo pipefail;

source /opt/rh/gcc-toolset-14/enable;
export CC=/opt/rh/gcc-toolset-14/root/bin/gcc CXX=/opt/rh/gcc-toolset-14/root/bin/g++;

# Clear stale CMake cache if the compiler changed
if [ -f "${BUILD_BASE_DIR}/CMakeCache.txt" ]; then
  CACHED_CXX=$(grep -m1 'CMAKE_CXX_COMPILER:' "${BUILD_BASE_DIR}/CMakeCache.txt" | cut -d= -f2 || true);
  CURRENT_CXX=$(command -v "$CXX");
  if [ -n "$CACHED_CXX" ] && [ "$CACHED_CXX" != "$CURRENT_CXX" ]; then
    echo "Compiler changed ($CACHED_CXX -> $CURRENT_CXX), clearing CMake cache";
    rm -f "${BUILD_BASE_DIR}/CMakeCache.txt";
  fi
fi

if [ "$ENABLE_SCCACHE" = "ON" ]; then
  if [ -n "${SCCACHE_NO_DIST_COMPILE:-}" ]; then
    export SCCACHE_NO_DIST_COMPILE=1;
  fi
  # Source the setup so its automatic local-fallback export reaches the build.
  source /sccache_setup.sh;
  EXTRA_CMAKE_FLAGS="${EXTRA_CMAKE_FLAGS} -DCMAKE_C_COMPILER_LAUNCHER=sccache -DCMAKE_CXX_COMPILER_LAUNCHER=sccache -DCMAKE_CUDA_COMPILER_LAUNCHER=sccache";
  export NVCC_APPEND_FLAGS="${NVCC_APPEND_FLAGS:+$NVCC_APPEND_FLAGS }-t=100";
fi

# Build cuGeo's Velox adapter and its Presto plugin; Velox fetches cuGeo into
# _deps/cugeo-src. The build tree is a cache mount, so VELOX_ENABLE_CUGEO is
# always set, to override a previous build's.
if [ "$WITH_CUGEO" != "ON" ]; then
  EXTRA_CMAKE_FLAGS="${EXTRA_CMAKE_FLAGS} -DVELOX_ENABLE_CUGEO=OFF";
else
  EXTRA_CMAKE_FLAGS="${EXTRA_CMAKE_FLAGS} -DVELOX_ENABLE_CUGEO=ON";
  export cugeo_SOURCE=BUNDLED;
  # BEGIN cuGeo SSH access: clone with the forwarded agent, checking GitLab's
  # host key. Remove this block when cuGeo is public.
  printf '%s\n' "${CUGEO_KNOWN_HOSTS}" > /tmp/cugeo_known_hosts;
  export GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/tmp/cugeo_known_hosts";
  # END cuGeo SSH access.
  # cuGeo's ABI generator loads libclang 21, which the dependency image unpacks
  # beside the system's newer clang, with its resource headers.
  export LIBCLANG_PATH=/opt/libclang-21/usr/lib64/libclang.so.21.1;
  export BINDGEN_EXTRA_CLANG_ARGS="-resource-dir=/opt/libclang-21/usr/lib/clang/21";
fi

make --directory="/presto_native_staging/presto" cmake-and-build BUILD_TYPE=${BUILD_TYPE} BUILD_DIR="" BUILD_BASE_DIR=${BUILD_BASE_DIR};

if [ "$ENABLE_SCCACHE" = "ON" ]; then
  echo "Post-build sccache statistics:";
  sccache --show-adv-stats;
fi

!(LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/usr/local/lib ldd ${BUILD_BASE_DIR}/presto_cpp/main/presto_server | grep "not found" | grep -v -E "libcuda\.so|libnvidia");
LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/usr/local/lib ldd ${BUILD_BASE_DIR}/presto_cpp/main/presto_server | awk 'NF == 4 && $3 != "not" && $1 !~ /libcuda\.so|libnvidia/ { system("cp " $3 " /runtime-libraries") }';
cp ${BUILD_BASE_DIR}/presto_cpp/main/presto_server /usr/bin;

# Report what cuGeo built (the build tree is a cache mount, not in the image),
# and keep the plugin and the library it loads.
mkdir -p /runtime-plugin;
if [ "$WITH_CUGEO" = "ON" ]; then
  git -C ${BUILD_BASE_DIR}/_deps/cugeo-src rev-parse HEAD;
  CUGEO_BUILD=${BUILD_BASE_DIR}/_deps/cugeo-build;
  ls -l ${CUGEO_BUILD}/libcugeo_geometry_velox_gpu.a ${CUGEO_BUILD}/cuda/libcugeo_geometry_cuda.so ${CUGEO_BUILD}/presto/libcugeo_geometry_presto.so;
  cp ${CUGEO_BUILD}/cuda/libcugeo_geometry_cuda.so /runtime-libraries;
  cp ${CUGEO_BUILD}/presto/libcugeo_geometry_presto.so /runtime-plugin;
fi
EOF

RUN mkdir /usr/lib64/presto-native-libs && \
    cp /runtime-libraries/* /usr/lib64/presto-native-libs/ && \
    echo "/usr/lib64/presto-native-libs" > /etc/ld.so.conf.d/presto_native.conf && \
    ldconfig

# The worker's default plugin directory is "plugin" under its working
# directory, "/". It loads every shared library there as a plugin, so only
# plugins go in it (--with-cugeo: libcugeo_geometry_presto.so).
RUN if [ -n "$(ls -A /runtime-plugin)" ]; then mkdir -p /plugin && cp /runtime-plugin/* /plugin/; fi

COPY velox-testing/presto/docker/launch_presto_servers.sh velox-testing/presto/docker/presto_profiling_wrapper.sh /opt

ENV LIBCUDF_KERNEL_CACHE_PATH=/var/lib/presto/data/libcudf-cache

ARG PRESTO_SHA
ARG PRESTO_BRANCH
ARG PRESTO_REPOSITORY
ARG VELOX_SHA
ARG VELOX_BRANCH
ARG VELOX_REPOSITORY
LABEL velox-testing.presto.sha=${PRESTO_SHA} \
      velox-testing.presto.branch=${PRESTO_BRANCH} \
      velox-testing.presto.repository=${PRESTO_REPOSITORY} \
      velox-testing.velox.sha=${VELOX_SHA} \
      velox-testing.velox.branch=${VELOX_BRANCH} \
      velox-testing.velox.repository=${VELOX_REPOSITORY}
# Build the JSON with python so values are properly escaped (branch/repo can
# contain characters that would break a raw printf, e.g. a double-quote).
RUN mkdir -p /opt/velox-testing && \
    python3 -c 'import json, sys; keys = ["presto_sha", "presto_branch", "presto_repo", "velox_sha", "velox_branch", "velox_repo"]; json.dump(dict(zip(keys, sys.argv[1:])), open("/opt/velox-testing/provenance.json", "w"))' \
    "${PRESTO_SHA}" "${PRESTO_BRANCH}" "${PRESTO_REPOSITORY}" \
    "${VELOX_SHA}" "${VELOX_BRANCH}" "${VELOX_REPOSITORY}"

CMD ["bash", "/opt/presto_profiling_wrapper.sh"]
