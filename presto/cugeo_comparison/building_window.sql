-- Buildings inside a box window: a filter joining comparisons of all four box
-- measures with AND, over Europe, with the buildings' area and largest vertex
-- count above it, in a global aggregation.
SELECT count(*) AS buildings,
       sum(ST_Area(g)) AS total_area,
       max(ST_NumPoints(g)) AS max_vertices
FROM (SELECT ST_GeomFromBinary(b_boundary) AS g FROM building)
WHERE ST_XMin(g) >= -10 AND ST_YMin(g) >= 35 AND ST_XMax(g) <= 40 AND ST_YMax(g) <= 70
