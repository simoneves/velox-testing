-- ST_X and ST_Y of the pickup Points, projected under a global aggregation
-- and with ST_X in a filter (the pickups east of the prime meridian).
SELECT count(*) AS trips,
       sum(ST_X(g)) AS x_sum,
       max(ST_Y(g)) AS max_y
FROM (SELECT ST_GeomFromBinary(t_pickuploc) AS g FROM trip)
WHERE ST_X(g) > 0
