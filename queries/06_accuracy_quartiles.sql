-- Q6. Split forecasters into four equal groups by accuracy. How far apart are the groups?
-- Technique: NTILE(4) gives each row its quartile (1 = least accurate).
WITH per_forecaster AS (
    SELECT f.forecaster_id, f.source_type,
           COUNT(*)       AS calls,
           AVG(sp.points) AS accuracy
    FROM scored_predictions sp
    JOIN forecasters f USING (forecaster_id)
    GROUP BY f.forecaster_id, f.source_type
    HAVING COUNT(*) >= 20
),
bucketed AS (
    SELECT *, NTILE(4) OVER (ORDER BY accuracy) AS quartile
    FROM per_forecaster
)
SELECT quartile,
       COUNT(*)                                         AS forecasters,
       ROUND(100 * MIN(accuracy), 1)                    AS min_accuracy_pct,
       ROUND(100 * MAX(accuracy), 1)                    AS max_accuracy_pct,
       ROUND(100 * AVG(accuracy), 1)                    AS avg_accuracy_pct,
       COUNT(*) FILTER (WHERE source_type <> 'Wall Street analyst') AS youtube_or_x
FROM bucketed
GROUP BY quartile
ORDER BY quartile;
