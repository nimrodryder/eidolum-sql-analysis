-- Q3. What is each forecaster's longest run of consecutive hits?
-- Technique: "gaps and islands". Number every call of a forecaster in date order,
-- and separately number the calls inside each outcome. Within one unbroken run
-- of the same outcome, the difference between the two numbers stays the same,
-- so that difference identifies the run.
-- Note: this is a random sample, so a streak here is a streak within the sample.
WITH ordered AS (
    SELECT
        forecaster_id,
        prediction_date,
        outcome,
        ROW_NUMBER() OVER (PARTITION BY forecaster_id ORDER BY prediction_date, prediction_id)
      - ROW_NUMBER() OVER (PARTITION BY forecaster_id, outcome ORDER BY prediction_date, prediction_id)
            AS run_id
    FROM predictions
),
hit_runs AS (
    SELECT forecaster_id, run_id,
           COUNT(*)             AS run_length,
           MIN(prediction_date) AS run_start,
           MAX(prediction_date) AS run_end
    FROM ordered
    WHERE outcome = 'hit'
    GROUP BY forecaster_id, run_id
),
best_run AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY forecaster_id ORDER BY run_length DESC, run_start) AS rn
    FROM hit_runs
)
SELECT f.name, f.source_type, b.run_length AS longest_hit_streak, b.run_start, b.run_end
FROM best_run b
JOIN forecasters f USING (forecaster_id)
WHERE b.rn = 1
ORDER BY longest_hit_streak DESC, f.name COLLATE "C"  -- byte order, same on every server
LIMIT 10;
