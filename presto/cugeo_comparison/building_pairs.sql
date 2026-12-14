-- Overlapping building pairs: a self-join of the Polygon column by
-- ST_Intersects, each pair in both orders and each building with itself.
-- cuGeo runs it only over a column declared valid.
SELECT count(*) AS pairs,
       count_if(b1.b_buildingkey = b2.b_buildingkey) AS self_pairs
FROM building b1
JOIN building b2 ON ST_Intersects(ST_GeomFromBinary(b1.b_boundary), ST_GeomFromBinary(b2.b_boundary))
