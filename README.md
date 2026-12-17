# Who calls the market right? SQL analysis of 25,000 graded stock predictions

Eleven PostgreSQL queries on a sample of 25,000 graded stock calls from [Eidolum](https://www.eidolum.com),
a site that tracks public stock calls by Wall Street analysts, YouTube creators and X accounts and grades
each one against what the stock actually did.

Each query answers one business question and uses one SQL technique that analyst and data engineering
work relies on: CTEs, window functions (`RANK`, `ROW_NUMBER`, `LAG`, `NTILE`, running and rolling
aggregates), gaps and islands, self-joins, anti-joins and data quality checks.

The same data feeds the [Power BI dashboard](https://github.com/nimrodryder/stock-prediction-accuracy-powerbi).
This repo answers the questions a dashboard can't answer easily.

![CI](https://github.com/nimrodryder/eidolum-sql-analysis/actions/workflows/sql.yml/badge.svg)

## Questions and answers

| # | Question | Technique | Answer (from `results/`) |
| --- | --- | --- | --- |
| [Q0](queries/00_overview.sql) | How many calls per source, and how accurate? | `GROUP BY` + `SUM(COUNT(*)) OVER ()` for share of total | 53.8% overall. Wall Street 54.0% (95% of calls), YouTube 56.6%, X 40.1%. |
| [Q1](queries/01_monthly_trend_rolling.sql) | Is accuracy getting better or worse? | CTE + rolling window `RANGE BETWEEN INTERVAL '2 months' PRECEDING` | No steady trend. The 3-month rolling accuracy moved between 41% and 65%, peaking in late 2023. |
| [Q2](queries/02_top_forecasters_per_source.sql) | Who are the top 5 in each source (20+ calls)? | `RANK() OVER (PARTITION BY ...)` | Top Wall Street names reach 85-96%, but on only 20-34 calls each. The best YouTube channel scored 75.3% on 73 calls. |
| [Q3](queries/03_longest_hit_streak.sql) | Longest run of consecutive hits? | Gaps and islands (difference of two `ROW_NUMBER`s) | JP Morgan: 28 hits in a row (May-Jul 2023). |
| [Q4](queries/04_forecaster_vs_source_average.sql) | Who beats their own source's average most (50+ calls)? | Window `SUM` per source over aggregated rows | Devin Ryan: 77.0% against a Wall Street average of 54.0% (+23 points). |
| [Q5](queries/05_month_over_month_volume.sql) | How did call volume change month over month? | `generate_series` calendar + `LEFT JOIN` + `LAG` + `NULLIF` | X calls in the sample grew from almost none to 238 in June 2026. |
| [Q6](queries/06_accuracy_quartiles.sql) | How far apart are the best and worst forecasters? | `NTILE(4)` | Top quartile averages 68.8%, bottom quartile 38.2%. YouTube and X accounts are twice as common in the bottom quartile (13) as in the top (6). |
| [Q7](queries/07_first_calls_vs_later.sql) | Do forecasters improve with time? | `ROW_NUMBER` + `COUNT(*) OVER` + `FILTER` | No. First 10 calls 53.3%, later calls 53.2%; 109 forecasters improved and 111 got worse. |
| [Q8](queries/08_disagreements.sql) | When two forecasters disagreed on a stock in the same week, who won? | Self-join | A tie: of 393 bullish vs bearish pairs, the bullish side alone hit 151 times and the bearish side alone 152. |
| [Q9](queries/09_data_quality_checks.sql) | Can the data be trusted? | Anti-joins, `NOT EXISTS`, `GROUP BY ... HAVING`, `UNION ALL` | No orphan rows. 16 duplicate copies of calls, and 113 calls whose evaluation date doesn't match the window (see below). |
| [Q10](queries/10_deduplicate.sql) | Do the duplicates change the headline number? | `ROW_NUMBER()` to keep one row per group | No: 53.79% before and after removing them. |

Accuracy counts a hit as 1, a near miss as 0.5 and a miss as 0, the same rule as the dashboard.
The rule lives in one place, the `scored_predictions` view in [`sql/01_schema.sql`](sql/01_schema.sql).

## Two details worth a look

**Rolling averages over thin months (Q1).** The rolling value pools the calls of three months
(sum of points / sum of calls) instead of averaging three monthly percentages, so a month with 11 calls
does not weigh as much as a month with 900. `RANGE` with an interval, rather than `ROWS BETWEEN 2 PRECEDING`,
also keeps the window at three calendar months if a month is missing.

**`LAG` reads the previous row, not the previous month (Q5).** X has months with no calls. Without a
calendar, `LAG` would compare October with July and report a fake month-over-month change.
The query builds every source x month pair with `generate_series`, fills empty months with 0 and only
then applies `LAG`.

## Data quality findings (Q9)

- **16 extra copies** of the same call (same forecaster, ticker, date, direction and window), 9 of them on
  European listings such as `.DE` and `.SW` tickers. Q10 shows they don't move the overall accuracy.
- **113 calls** where `evaluation_date` is not `prediction_date + window_days`: 100 are one day late and
  7 are one or two days early, which looks like rounding at day boundaries. 6 calls have a 365-day window
  but were evaluated 90 days after the call; those are worth checking in the source system.
- 1,066 of 4,483 tickers have the sector `Other` (no sector in the source).

## Data model

A star schema with keys, foreign keys and `CHECK` constraints, so bad rows fail at load time.

```
forecasters (678)  ──┐
                     ├──< predictions (fact, 25,000 rows)
tickers (4,483)    ──┘
```

| Table | Grain | Columns |
| --- | --- | --- |
| `predictions` | one graded call | prediction_id, forecaster_id, ticker, prediction_date, evaluation_date, direction, window_days, outcome |
| `forecasters` | one forecaster | forecaster_id, name, source_type |
| `tickers` | one security | ticker, sector, asset_type |

The sample was taken from Eidolum's PostgreSQL database with a read-only query
([export query](https://github.com/nimrodryder/stock-prediction-accuracy-powerbi/blob/main/sql/export_snapshot.sql)):
graded calls from January 2023 onward by forecasters with at least 35 graded calls, then a fixed
random sample of 25,000.

## Run it

Needs PostgreSQL 16 (or newer) and Python 3.

```bash
createdb eidolum
PGDATABASE=eidolum python run_all.py          # build tables, load data/, run every query, write results/
PGDATABASE=eidolum python run_all.py --check  # same, but fail if any result differs from results/
```

GitHub Actions runs `--check` against a fresh PostgreSQL 16 container on every push, so the numbers in
this README always match what the queries return.

## Files

```
sql/01_schema.sql     tables, constraints, indexes, scored_predictions view
sql/02_load.sql       loads the CSVs with \copy
queries/              one file per question (Q0-Q10), each with a comment saying what it answers and how
results/              output of each query as CSV
data/                 the 25,000-call sample (same files as the Power BI repo)
run_all.py            builds the database and runs or checks every query
```

## Limits

- This is a random sample, so one forecaster's numbers here are an estimate, not their full record.
  Small counts (20-30 calls) can make a forecaster look better or worse than they are.
- Few calls fall after June 2026, so the last months in Q1 and Q5 are thin.
- The data holds only public forecaster display names already shown on eidolum.com: no prices, targets,
  quotes, links or personal information.
- Nothing here is investment advice.
