-- Each country's extent: the four box measures over every zone, a column of
-- Polygons and MultiPolygons declared as both, grouped by country.
SELECT z_country,
       count(*) AS zones,
       min(ST_XMin(g)) AS min_x,
       min(ST_YMin(g)) AS min_y,
       max(ST_XMax(g)) AS max_x,
       max(ST_YMax(g)) AS max_y
FROM (SELECT z_country, ST_GeomFromBinary(z_boundary) AS g FROM zone)
GROUP BY z_country
ORDER BY z_country
