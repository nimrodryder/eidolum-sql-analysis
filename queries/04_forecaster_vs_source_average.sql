-- Q4. How does each forecaster compare with the average of their own source?
-- A YouTuber should be compared with YouTubers, not with Wall Street analysts.
-- Technique: aggregate per forecaster in a CTE, then window SUMs with
-- PARTITION BY source to get the pooled source accuracy on every row.
WITH per_forecaster AS (
    SELECT f.forecaster_id, f.name, f.source_type,
           COUNT(*)       AS calls,
           SUM(sp.points) AS points
    FROM scored_predictions sp
    JOIN forecasters f USING (forecaster_id)
    GROUP BY f.forecaster_id, f.name, f.source_type
),
with_source AS (
    SELECT *,
           points / calls                                         AS accuracy,
           SUM(points) OVER (PARTITION BY source_type)
         / SUM(calls)  OVER (PARTITION BY source_type)            AS source_accuracy
    FROM per_forecaster
)
SELECT name, source_type, calls,
       ROUND(100 * accuracy, 1)                     AS accuracy_pct,
       ROUND(100 * source_accuracy, 1)              AS source_accuracy_pct,
       ROUND(100 * (accuracy - source_accuracy), 1) AS points_above_source
FROM with_source
WHERE calls >= 50
ORDER BY points_above_source DESC, name COLLATE "C"  -- byte order, same on every server
LIMIT 15;
