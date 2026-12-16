-- SpatialBench Q5: per customer and pickup month, the area of the convex hull
-- of the drop-off points, for groups of more than five trips. cuGeo runs the
-- partial convex_hull_agg over the Point column t_dropoffloc; the final step
-- runs on Velox.
SELECT c.c_custkey, c.c_name AS customer_name, date_trunc('month', t.t_pickuptime) AS pickup_month,
       ST_Area(convex_hull_agg(ST_GeomFromBinary(t.t_dropoffloc))) AS monthly_travel_hull_area,
       count(*) AS dropoff_count
FROM trip t JOIN customer c ON t.t_custkey = c.c_custkey
GROUP BY c.c_custkey, c.c_name, date_trunc('month', t.t_pickuptime)
HAVING count(*) > 5
ORDER BY monthly_travel_hull_area DESC, c.c_custkey ASC, pickup_month ASC
LIMIT 100
