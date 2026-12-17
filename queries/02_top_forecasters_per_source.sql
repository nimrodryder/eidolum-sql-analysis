-- Q2. Who are the 5 most accurate forecasters in each source?
-- Only forecasters with at least 20 graded calls, so three lucky calls can't win.
-- Technique: RANK() with PARTITION BY (a "top N per group" query).
WITH per_forecaster AS (
    SELECT
        f.forecaster_id,
        f.name,
        f.source_type,
        COUNT(*)         AS calls,
        AVG(sp.points)   AS accuracy
    FROM scored_predictions sp
    JOIN forecasters f USING (forecaster_id)
    GROUP BY f.forecaster_id, f.name, f.source_type
    HAVING COUNT(*) >= 20
),
ranked AS (
    SELECT *,
           RANK() OVER (PARTITION BY source_type ORDER BY accuracy DESC) AS rank_in_source
    FROM per_forecaster
)
SELECT source_type, rank_in_source, name, calls, ROUND(100 * accuracy, 1) AS accuracy_pct
FROM ranked
WHERE rank_in_source <= 5
ORDER BY source_type, rank_in_source, name COLLATE "C";  -- byte order, same on every server
