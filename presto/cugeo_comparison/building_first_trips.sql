-- Sampled pickups inside each building, as ST_Contains(building, pickup), with
-- the building listed first: Presto probes with the Polygons and builds on the
-- Points, and the adapter swaps the inputs and gathers the scanned buildings
-- into one build driver. Grouped, ordered and limited. (One trip in 100, since
-- the build side is copied to every task.)
SELECT b.b_buildingkey,
       count(*) AS pickups
FROM building b
JOIN (SELECT t_pickuploc FROM trip WHERE t_tripkey % 100 = 0) t
  ON ST_Contains(ST_GeomFromBinary(b.b_boundary), ST_GeomFromBinary(t.t_pickuploc))
GROUP BY b.b_buildingkey
ORDER BY pickups DESC, b.b_buildingkey
LIMIT 20
