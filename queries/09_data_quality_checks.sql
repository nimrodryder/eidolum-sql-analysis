-- Q9. Data quality checks to run before trusting any number above.
-- One row per check. "problems" should be 0 unless the check is marked (info).
-- Techniques: anti-join (LEFT JOIN ... IS NULL and NOT EXISTS), GROUP BY ... HAVING
-- for duplicates, UNION ALL to stack the checks into one result.
SELECT 1 AS check_no, 'predictions with unknown forecaster' AS check_name, COUNT(*) AS problems
FROM predictions p
LEFT JOIN forecasters f USING (forecaster_id)
WHERE f.forecaster_id IS NULL

UNION ALL
SELECT 2, 'predictions with unknown ticker', COUNT(*)
FROM predictions p
LEFT JOIN tickers t USING (ticker)
WHERE t.ticker IS NULL

UNION ALL
SELECT 3, 'forecasters with no calls in the sample', COUNT(*)
FROM forecasters f
WHERE NOT EXISTS (SELECT 1 FROM predictions p WHERE p.forecaster_id = f.forecaster_id)

UNION ALL
SELECT 4, 'extra copies of the same call (forecaster, ticker, date, direction, window)',
       COALESCE(SUM(copies - 1), 0)
FROM (
    SELECT COUNT(*) AS copies
    FROM predictions
    GROUP BY forecaster_id, ticker, prediction_date, direction, window_days
    HAVING COUNT(*) > 1
) d

UNION ALL
SELECT 5, 'evaluation_date not equal to prediction_date + window_days', COUNT(*)
FROM predictions
WHERE evaluation_date <> prediction_date + window_days

UNION ALL
SELECT 6, '(info) tickers with sector ''Other''', COUNT(*)
FROM tickers
WHERE sector = 'Other'

ORDER BY check_no;
