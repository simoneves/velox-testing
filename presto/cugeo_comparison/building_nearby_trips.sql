-- Sampled pickups within 0.0045 of each building, with the building listed
-- first: Presto probes with the Polygons and builds on the Points, and the
-- adapter swaps the inputs to run it as a DWithin join. Grouped, ordered and
-- limited. (One trip in 100, since the build side is copied to every task.)
SELECT b.b_buildingkey,
       count(*) AS nearby_pickups
FROM building b
JOIN (SELECT t_pickuploc FROM trip WHERE t_tripkey % 100 = 0) t
  ON ST_Distance(ST_GeomFromBinary(b.b_boundary), ST_GeomFromBinary(t.t_pickuploc)) <= 0.0045
GROUP BY b.b_buildingkey
ORDER BY nearby_pickups DESC, b.b_buildingkey
LIMIT 20
