-- zone_top_trips by ST_Contains of each pickup Point in a zone, with the
-- zone first: the zones of the 1000 trips with the highest tips. The zone
-- column holds Polygons and MultiPolygons; cuGeo runs the join only when it
-- is declared valid.
SELECT z.z_zonekey, z.z_name, COUNT(*) AS trip_count
FROM zone z
JOIN (SELECT t.t_pickuploc FROM trip t ORDER BY t.t_tip DESC, t.t_tripkey ASC LIMIT 1000) top_trips
  ON ST_Contains(ST_GeomFromBinary(z.z_boundary), ST_GeomFromBinary(top_trips.t_pickuploc))
GROUP BY z.z_zonekey, z.z_name
ORDER BY trip_count DESC, z.z_zonekey ASC
