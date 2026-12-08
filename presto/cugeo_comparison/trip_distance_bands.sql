-- Comparisons of each trip's pickup-to-dropoff distance with constants,
-- projected and counted: the trips that moved at all (<>), and those beyond
-- two thresholds (>=), in a global aggregation.
SELECT count(*) AS trips,
       count_if(ST_Distance(ST_GeomFromBinary(t_pickuploc), ST_GeomFromBinary(t_dropoffloc)) <> 0) AS moved,
       count_if(ST_Distance(ST_GeomFromBinary(t_pickuploc), ST_GeomFromBinary(t_dropoffloc)) >= 0.01) AS beyond_0_01,
       count_if(ST_Distance(ST_GeomFromBinary(t_pickuploc), ST_GeomFromBinary(t_dropoffloc)) >= 0.1) AS beyond_0_1
FROM trip
