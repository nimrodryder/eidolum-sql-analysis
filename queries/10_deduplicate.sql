-- Q10. Remove the duplicate calls found in Q9 and check how much the headline number moves.
-- Technique: ROW_NUMBER() over the columns that define "the same call";
-- keep row 1 of each group (the lowest prediction_id) and drop the rest.
-- In a real pipeline this would be a view or a DELETE ... WHERE prediction_id IN (...).
WITH numbered AS (
    SELECT sp.*,
           ROW_NUMBER() OVER (
               PARTITION BY forecaster_id, ticker, prediction_date, direction, window_days
               ORDER BY prediction_id
           ) AS copy_no
    FROM scored_predictions sp
),
deduped AS (
    SELECT * FROM numbered WHERE copy_no = 1
)
SELECT 'before' AS version, COUNT(*) AS calls, ROUND(100 * AVG(points), 2) AS accuracy_pct
FROM scored_predictions
UNION ALL
SELECT 'after', COUNT(*), ROUND(100 * AVG(points), 2)
FROM deduped;
