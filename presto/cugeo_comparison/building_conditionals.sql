-- Spatial calls in conditional expressions beyond CASE WHEN c THEN v END:
-- a non-NULL ELSE, two WHEN arms, arithmetic inside an IF branch, and
-- coalesce. cuGeo refuses each of them, so this query runs on the CPU and
-- the comparison reports it as not lowered until cuGeo lowers them all.
SELECT count(*) AS buildings,
       sum(CASE WHEN k % 2 = 0 THEN ST_XMin(g) ELSE 0 END) AS even_min_x_sum,
       sum(CASE WHEN k % 3 = 0 THEN ST_XMin(g) WHEN k % 3 = 1 THEN ST_YMin(g) END) AS arm_sum,
       sum(IF(k % 2 = 0, ST_XMax(g) - ST_XMin(g))) AS even_width_sum,
       sum(coalesce(ST_Area(g), 0)) AS area_sum
FROM (SELECT b_buildingkey AS k, ST_GeomFromBinary(b_boundary) AS g FROM building)
