-- Q5. How did the number of calls change from one month to the next, per source?
-- Technique: LAG() reads the previous row in the same partition.
-- Trap: LAG returns the previous ROW, not the previous MONTH. X has months with
-- no calls, so without a calendar LAG would compare October with July.
-- A generated calendar (generate_series) + LEFT JOIN fills empty months with 0.
-- NULLIF(..., 0) avoids dividing by zero after an empty month.
WITH months AS (
    SELECT generate_series(DATE '2025-07-01', DATE '2026-06-01', INTERVAL '1 month')::date AS month
),
sources AS (
    SELECT DISTINCT source_type FROM forecasters
),
calendar AS (
    SELECT s.source_type, m.month
    FROM sources s CROSS JOIN months m
),
monthly AS (
    SELECT f.source_type,
           date_trunc('month', p.prediction_date)::date AS month,
           COUNT(*) AS calls
    FROM predictions p
    JOIN forecasters f USING (forecaster_id)
    GROUP BY 1, 2
),
filled AS (
    SELECT c.source_type, c.month, COALESCE(m.calls, 0) AS calls
    FROM calendar c
    LEFT JOIN monthly m USING (source_type, month)
)
SELECT source_type, month, calls,
       LAG(calls) OVER w AS prev_month_calls,
       ROUND(100.0 * (calls - LAG(calls) OVER w) / NULLIF(LAG(calls) OVER w, 0), 1) AS pct_change
FROM filled
WINDOW w AS (PARTITION BY source_type ORDER BY month)
ORDER BY source_type, month;
