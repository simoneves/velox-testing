-- The four box measures over the buildings north of the equator, with a
-- spatial filter on ST_YMin (about half the buildings pass), a CASE guard and
-- a global aggregation.
SELECT count(*) AS buildings,
       max(ST_YMax(g)) AS max_y,
       avg(ST_XMax(g)) AS mean_max_x,
       min(ST_XMin(g)) AS min_x,
       sum(CASE WHEN b_buildingkey % 2 = 0 THEN ST_YMin(g) END) AS even_min_y_sum
FROM (SELECT b_buildingkey, ST_GeomFromBinary(b_boundary) AS g FROM building)
WHERE ST_YMin(g) > 0
