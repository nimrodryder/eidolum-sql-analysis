-- Q7. Do forecasters get better with time? Compare each forecaster's first
-- 10 calls in the sample with all their later calls.
-- Technique: ROW_NUMBER() to number calls in date order, then conditional
-- aggregation (FILTER) to split them into two columns.
WITH numbered AS (
    SELECT forecaster_id, points,
           ROW_NUMBER() OVER (PARTITION BY forecaster_id ORDER BY prediction_date, prediction_id) AS call_no,
           COUNT(*)     OVER (PARTITION BY forecaster_id)                                         AS total_calls
    FROM scored_predictions
),
per_forecaster AS (
    SELECT forecaster_id,
           AVG(points) FILTER (WHERE call_no <= 10) AS first_10_accuracy,
           AVG(points) FILTER (WHERE call_no > 10)  AS later_accuracy
    FROM numbered
    WHERE total_calls >= 30
    GROUP BY forecaster_id
)
SELECT COUNT(*)                                                    AS forecasters,
       ROUND(100 * AVG(first_10_accuracy), 1)                      AS avg_first_10_pct,
       ROUND(100 * AVG(later_accuracy), 1)                         AS avg_later_pct,
       COUNT(*) FILTER (WHERE later_accuracy > first_10_accuracy)  AS improved,
       COUNT(*) FILTER (WHERE later_accuracy < first_10_accuracy)  AS got_worse,
       COUNT(*) FILTER (WHERE later_accuracy = first_10_accuracy)  AS same
FROM per_forecaster;
