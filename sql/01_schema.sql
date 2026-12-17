-- Star schema: one fact table (predictions) and two dimension tables.
SET client_min_messages = warning;
DROP VIEW IF EXISTS scored_predictions;
DROP TABLE IF EXISTS predictions;
DROP TABLE IF EXISTS forecasters;
DROP TABLE IF EXISTS tickers;

CREATE TABLE forecasters (
    forecaster_id  integer PRIMARY KEY,
    name           text    NOT NULL,
    source_type    text    NOT NULL
        CHECK (source_type IN ('Wall Street analyst', 'YouTube', 'X'))
);

CREATE TABLE tickers (
    ticker      text PRIMARY KEY,
    sector      text NOT NULL,
    asset_type  text NOT NULL CHECK (asset_type IN ('Stock', 'ETF', 'Crypto'))
);

CREATE TABLE predictions (
    prediction_id    integer PRIMARY KEY,
    forecaster_id    integer NOT NULL REFERENCES forecasters (forecaster_id),
    ticker           text    NOT NULL REFERENCES tickers (ticker),
    prediction_date  date    NOT NULL,
    evaluation_date  date    NOT NULL,
    direction        text    NOT NULL CHECK (direction IN ('bullish', 'bearish')),
    window_days      integer NOT NULL CHECK (window_days > 0),
    outcome          text    NOT NULL CHECK (outcome IN ('hit', 'near', 'miss')),
    CHECK (evaluation_date >= prediction_date)
);

-- Indexes for the joins and per-forecaster time ordering used in queries/.
CREATE INDEX idx_predictions_forecaster_date ON predictions (forecaster_id, prediction_date);
CREATE INDEX idx_predictions_ticker_date     ON predictions (ticker, prediction_date);

-- One place for the scoring rule: hit = 1, near = 0.5, miss = 0.
CREATE VIEW scored_predictions AS
SELECT p.*,
       CASE p.outcome WHEN 'hit' THEN 1.0 WHEN 'near' THEN 0.5 ELSE 0.0 END AS points
FROM predictions p;
