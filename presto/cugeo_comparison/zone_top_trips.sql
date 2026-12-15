-- SpatialBench Q4: the zones of the 1000 trips with the highest tips, by
-- ST_Within of each pickup point in a zone. The zone column holds Polygons and
-- MultiPolygons; cuGeo runs the join only when it is declared valid.
SELECT z.z_zonekey, z.z_name, COUNT(*) AS trip_count
FROM zone z
JOIN (SELECT t.t_pickuploc FROM trip t ORDER BY t.t_tip DESC, t.t_tripkey ASC LIMIT 1000) top_trips
  ON ST_Within(ST_GeomFromBinary(top_trips.t_pickuploc), ST_GeomFromBinary(z.z_boundary))
GROUP BY z.z_zonekey, z.z_name
ORDER BY trip_count DESC, z.z_zonekey ASC
