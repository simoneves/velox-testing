-- The four box measures over every zone, a column of Polygons and
-- MultiPolygons declared as both: the zones' overall extent, and the largest
-- northern edge of the even zones under a CASE guard, in a global aggregation.
SELECT count(*) AS zones,
       min(ST_XMin(g)) AS min_x,
       min(ST_YMin(g)) AS min_y,
       max(ST_XMax(g)) AS max_x,
       max(ST_YMax(g)) AS max_y,
       max(CASE WHEN z_zonekey % 2 = 0 THEN ST_YMax(g) END) AS even_max_y
FROM (SELECT z_zonekey, ST_GeomFromBinary(z_boundary) AS g FROM zone)
