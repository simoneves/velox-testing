-- The four box measures and ST_NumPoints of the dropoff Points, with a
-- spatial filter on ST_YMin (the dropoffs north of the equator) and a global
-- aggregation: the Point side of building_extents.
SELECT count(*) AS trips,
       max(ST_YMax(g)) AS max_y,
       avg(ST_XMax(g)) AS mean_max_x,
       min(ST_XMin(g)) AS min_x,
       sum(ST_YMin(g)) AS min_y_sum,
       max(ST_NumPoints(g)) AS max_points
FROM (SELECT ST_GeomFromBinary(t_dropoffloc) AS g FROM trip)
WHERE ST_YMin(g) > 0
