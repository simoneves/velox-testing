-- Two measures of one column: the buildings' box widths and heights by
-- arithmetic, under a filter comparing two bounds of one axis strictly
-- (ST_XMin < ST_XMax, which drops boxes of zero width).
SELECT count(*) AS buildings,
       sum(ST_XMax(g) - ST_XMin(g)) AS width_sum,
       max(ST_YMax(g) - ST_YMin(g)) AS max_height
FROM (SELECT ST_GeomFromBinary(b_boundary) AS g FROM building)
WHERE ST_XMin(g) < ST_XMax(g)
