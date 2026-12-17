-- Q1. Is accuracy getting better or worse over time?
-- Monthly accuracy plus a 3-month rolling accuracy.
-- Technique: CTE + window frame. The rolling value pools the calls of the
-- 3 months (sum of points / sum of calls), so a thin month does not count
-- as much as a busy one. Averaging the three monthly percentages would not do that.
WITH monthly AS (
    SELECT
        date_trunc('month', prediction_date)::date AS month,
        COUNT(*)                                   AS calls,
        SUM(points)                                AS points
    FROM scored_predictions
    GROUP BY 1
)
SELECT
    month,
    calls,
    ROUND(100 * points / calls, 1) AS accuracy_pct,
    ROUND(100 * SUM(points) OVER w / SUM(calls) OVER w, 1) AS rolling_3m_accuracy_pct
FROM monthly
WINDOW w AS (ORDER BY month RANGE BETWEEN INTERVAL '2 months' PRECEDING AND CURRENT ROW)
ORDER BY month;
