-- The pairs of spatialbench_q9 before its LIMIT, counted: every pair the join
-- emits is checked. Its only cuGeo operators are the join's, so the run fails
-- when cuGeo does not run the join.
WITH b1 AS (SELECT b_buildingkey AS id, ST_GeomFromBinary(b_boundary) AS geom FROM building),
     b2 AS (SELECT b_buildingkey AS id, ST_GeomFromBinary(b_boundary) AS geom FROM building),
     pairs AS (
       SELECT b1.id AS building_1, b2.id AS building_2,
              ST_Area(b1.geom) AS area1, ST_Area(b2.geom) AS area2,
              ST_Area(ST_Intersection(b1.geom, b2.geom)) AS overlap_area
       FROM b1 JOIN b2 ON b1.id < b2.id AND ST_Intersects(b1.geom, b2.geom))
SELECT count(*) AS pairs
FROM pairs
