-- Run from the repository root:  psql -d eidolum -f sql/02_load.sql
\copy forecasters FROM 'data/forecasters.csv' WITH (FORMAT csv, HEADER true)
\copy tickers     FROM 'data/tickers.csv'     WITH (FORMAT csv, HEADER true)
\copy predictions FROM 'data/predictions.csv' WITH (FORMAT csv, HEADER true)
ANALYZE;
