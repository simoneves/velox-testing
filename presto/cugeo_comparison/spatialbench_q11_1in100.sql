-- SpatialBench Q11 on the trips with t_tripkey % 100 = 0: the trips whose
-- pickup and dropoff fall in different zones, by ST_Within of each point in a
-- zone. The full query takes the CPU worker hours at SF1. cuGeo runs the
-- second join only when z_zonekey is declared non-nullable and the zone column
-- is declared valid.
SELECT COUNT(*) AS cross_zone_trip_count
FROM trip t
JOIN zone pickup_zone ON ST_Within(ST_GeomFromBinary(t.t_pickuploc), ST_GeomFromBinary(pickup_zone.z_boundary))
JOIN zone dropoff_zone ON ST_Within(ST_GeomFromBinary(t.t_dropoffloc), ST_GeomFromBinary(dropoff_zone.z_boundary))
WHERE pickup_zone.z_zonekey != dropoff_zone.z_zonekey AND t.t_tripkey % 100 = 0
