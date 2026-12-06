-- Area, vertex count and centroid over every zone, a column of Polygons and
-- MultiPolygons declared as both, under a CASE guard, a spatial filter and a
-- global aggregation.
SELECT count(*) AS zones,
       sum(ST_NumPoints(g)) AS vertices,
       sum(ST_Area(g)) AS total_area,
       avg(ST_X(ST_Centroid(g))) AS mean_centroid_x,
       avg(ST_Y(ST_Centroid(g))) AS mean_centroid_y,
       sum(CASE WHEN z_zonekey % 2 = 0 THEN ST_Area(g) END) AS even_area
FROM (SELECT z_zonekey, ST_GeomFromBinary(z_boundary) AS g FROM zone)
WHERE ST_Area(g) > 0
