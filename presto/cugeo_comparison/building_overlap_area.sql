-- The overlap area of the building pairs of building_pairs: ST_Area of the
-- ST_Intersection of each pair, which cuGeo runs as one intersection-area
-- call when both columns are declared valid.
SELECT count(*) AS pairs,
       sum(ST_Area(ST_Intersection(ST_GeomFromBinary(b1.b_boundary), ST_GeomFromBinary(b2.b_boundary)))) AS overlap_area
FROM building b1
JOIN building b2 ON ST_Intersects(ST_GeomFromBinary(b1.b_boundary), ST_GeomFromBinary(b2.b_boundary))
