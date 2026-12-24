#!/bin/bash

# SPDX-FileCopyrightText: Copyright (c) 2026, NVIDIA CORPORATION.
# SPDX-License-Identifier: Apache-2.0

# Gets the sources for a from-scratch build of the Presto GPU worker with cuGeo:
# a cuGeo clone at main, the generated velox/ and presto/ folders, and
# velox-testing. It builds nothing. The VPN must be on.
#
# Usage: get_cugeo_presto_sources.sh [new-directory]    (default: ~/work/cugeo-scratch)
#
# The steps follow cuGeo's cugeo-geometry/backends/velox/DEVELOPMENT.md,
# "Run the Presto GPU worker".

set -euo pipefail

VELOX_TESTING_COMMIT=99f6d64bf3
WORK="$(realpath -m "${1:-$HOME/work/cugeo-scratch}")"
STACK="$WORK/stack"

if [[ -e "$WORK" ]]; then
  echo "ERROR: $WORK already exists. Give another directory, or move it aside." >&2
  exit 1
fi

mkdir -p "$WORK"
git clone https://gitlab-master.nvidia.com/geonemo/cugeo.git "$WORK/cugeo"

cd "$WORK/cugeo/cugeo-geometry"
uv run python backends/velox/tools/prepare-velox.py generate --output "$STACK"

git clone https://github.com/simoneves/velox-testing "$STACK/velox-testing"
git -C "$STACK/velox-testing" checkout --quiet "$VELOX_TESTING_COMMIT"

cat <<EOF

Sources are ready, at cuGeo $(git -C "$WORK/cugeo" rev-parse --short=10 HEAD).
Paste these lines before the build steps, in every new terminal:

export STACK="$STACK" CUGEO_DIR="$WORK/cugeo"
cd "\$STACK/velox-testing/presto/scripts"
EOF
