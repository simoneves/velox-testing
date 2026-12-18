-- Pickups inside a box window over Europe: a filter joining comparisons of
-- ST_X and ST_Y of the Points with AND.
SELECT count(*) AS trips
FROM (SELECT ST_GeomFromBinary(t_pickuploc) AS g FROM trip)
WHERE ST_X(g) >= -10 AND ST_Y(g) >= 35 AND ST_X(g) <= 40 AND ST_Y(g) <= 70
