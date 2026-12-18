-- building_nearby_trips with the Points listed first, in the join and in
-- ST_Distance: sampled pickups within 0.0045 of each building. Grouped,
-- ordered and limited. (One trip in 100, since the build side is copied to
-- every task.)
SELECT b.b_buildingkey,
       count(*) AS nearby_pickups
FROM (SELECT t_pickuploc FROM trip WHERE t_tripkey % 100 = 0) t
JOIN building b
  ON ST_Distance(ST_GeomFromBinary(t.t_pickuploc), ST_GeomFromBinary(b.b_boundary)) <= 0.0045
GROUP BY b.b_buildingkey
ORDER BY nearby_pickups DESC, b.b_buildingkey
LIMIT 20
