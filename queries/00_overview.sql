-- Q0. Overview: how many calls per source, and what share were right?
-- Accuracy = (hits + 0.5 * nears) / calls, the same rule as the Power BI dashboard.
-- Technique: GROUP BY + a window over the grouped result for "share of all calls".
SELECT
    f.source_type,
    COUNT(*)                                              AS calls,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)    AS pct_of_all_calls,
    ROUND(100 * AVG(sp.points), 1)                        AS accuracy_pct
FROM scored_predictions sp
JOIN forecasters f USING (forecaster_id)
GROUP BY f.source_type
ORDER BY calls DESC;
