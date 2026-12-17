-- Q8. When two forecasters disagreed on the same stock in the same week
-- (one bullish, one bearish, same evaluation window), how did each side do?
-- Technique: a self-join. The predictions table is joined to itself to pair
-- every bullish call with every bearish call on the same ticker and week.
-- p_down.forecaster_id <> p_up.forecaster_id keeps a forecaster from pairing with themself.
-- Both sides can be hits: a call with a price target is a hit when the price
-- reaches the target, and calls made on different days start from different prices.
WITH pairs AS (
    SELECT p_up.ticker,
           date_trunc('week', p_up.prediction_date)::date AS week,
           p_up.outcome   AS bullish_outcome,
           p_down.outcome AS bearish_outcome
    FROM predictions p_up
    JOIN predictions p_down
      ON  p_down.ticker = p_up.ticker
      AND date_trunc('week', p_down.prediction_date) = date_trunc('week', p_up.prediction_date)
      AND p_down.window_days = p_up.window_days
      AND p_down.direction = 'bearish'
      AND p_down.forecaster_id <> p_up.forecaster_id
    WHERE p_up.direction = 'bullish'
)
SELECT COUNT(*)                                                                    AS pairs,
       COUNT(DISTINCT (ticker, week))                                              AS ticker_weeks,
       COUNT(*) FILTER (WHERE bullish_outcome = 'hit' AND bearish_outcome <> 'hit') AS only_bullish_hit,
       COUNT(*) FILTER (WHERE bearish_outcome = 'hit' AND bullish_outcome <> 'hit') AS only_bearish_hit,
       COUNT(*) FILTER (WHERE bullish_outcome = 'hit' AND bearish_outcome = 'hit')  AS both_hit,
       COUNT(*) FILTER (WHERE bullish_outcome <> 'hit' AND bearish_outcome <> 'hit') AS neither_hit
FROM pairs;
