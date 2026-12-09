# E-commerce Funnel: Where Revenue Is Lost (REES46, Nov 2019)

![Dashboard](dashboard/1._Traffic_&_revenue.png)

### Where do customers drop off between view, cart, and purchase — and which segments hold the most lost revenue?

> **Status:** Complete. ETL, data-quality checks, funnel analysis, recommendations and the dashboard are done.

## Scenario (hypothetical brief)

An online store has traffic, but revenue is not growing. The data are real events from an online store; the brief is an exercise. The goal: find at which step of the view → cart → purchase funnel and in which segments the most customers and money are lost, check that the differences are not random, and propose concrete actions with an effect estimate.

## Key results

Average daily revenue fell 5.3% between Nov 4–10 and Nov 22–28 while traffic did not grow (users −7.6%, sessions −4.8%).

- **What drove it:** fewer visitors; a shift in smartphone purchases from Apple to cheaper Samsung and Xiaomi (prices of the same models unchanged, +0.1%); one category without `category_code` explains the whole drop in purchase count (−38%).
- **Where the money is:** about 54–55% of carts end without a purchase within 24 h. Smartphones hold 54–55% of the potential value of abandoned carts, and +1 pp of their cart-to-purchase conversion is worth ≈0.9–1.0% of revenue (upper bound).
- **Main recommendation:** abandoned-cart reminders for smartphones, validated with an A/B test; then Apple pricing and availability.
- **Limits:** one month; no traffic-source or payment data; Nov 14–17 excluded as a data-collection anomaly; cart tracking changed on Nov 8, so the funnel covers Nov 8–13 and Nov 18–30. Recommendations are hypotheses to test, not proven causes.

**Dashboard (Tableau Public):** https://public.tableau.com/app/profile/danylo.demchuk.da/viz/E-commerceFunnelWhereRevenueIsLostREES46Nov2019/1_Trafficrevenue

## What this project shows

- **Data engineering with PostgreSQL and Python:** a re-runnable ETL (raw → staging → core → marts) for 67.5M events, with automated quality checks that stop the pipeline and metrics logged on every run.
- **SQL analysis at scale:** a user–product funnel, a week-over-week decomposition of revenue and average purchase price (mix effect vs. within-category effect), window functions and CTEs, indexes, and timing measurements from 1M to 67.5M rows.
- **Analytical judgement:** found and excluded a 72-hour data-collection anomaly and a change in cart tracking before drawing conclusions; set the segment thresholds (X = 2.5 pp, N = 10,000 carts) before looking at the segment results; reported effect estimates as upper bounds, not forecasts.
- **Communication:** a four-screen Tableau Public dashboard where every screen title states the finding, plus a findings document with recommendations and the limits of the data.

## Data

- **Source:** Kaggle, [eCommerce behavior data from multi category store](https://www.kaggle.com/datasets/mkechinov/ecommerce-behavior-data-from-multi-category-store) (REES46 Marketing Platform).
- **Period and volume:** November 2019, 67,501,979 events.
- **Event:** product view (`view`), add to cart (`cart`), or purchase (`purchase`).
- **License:** "Data files © Original Authors" ([Kaggle](https://www.kaggle.com/datasets/mkechinov/ecommerce-behavior-data-from-multi-category-store)). Free to use with attribution: link to the dataset page and to [REES46 Marketing Platform](https://rees46.com). Author: Michael Kechinov; data collected by the [Open CDP](https://rees46.com/en/open-cdp) project.

Detailed description of columns, data quirks found, and decisions made: [`docs/data_exploration.md`](docs/data_exploration.md).

## Architecture

```
CSV → [Python: load_raw] → raw.events → [SQL: 04_staging] → staging.events
                                                              ↓
                          core.products + core.events ← [SQL: 05_load_core]
                                 ↓                              ↓
                  marts (daily_overview,               checks + metrics
                         user_product_funnel)
                                 ↓
                    CSV extracts → Tableau Public
```

| Layer | Purpose |
|---|---|
| `raw` | Data as in the CSV, all columns `text`. Loaded with `COPY` in chunks. |
| `staging` | Types, duplicate removal, empty rows and zero prices to `NULL`, removal of events without a session. |
| `core` | Analysis model: `core.products` (one row per product) and `core.events` (events referencing a product). |
| `marts` | Prepared tables for analysis and the dashboard. |

**Data model.** Two tables instead of one wide table, because product attributes are not duplicated across tens of millions of events. There are no separate user and session tables: they would contain only their own identifier. Price stays in events because it changes over time.

## Data quality control

The pipeline checks itself, and these checks passed on the full month:

- **Checks** (`sql/checks/`): each returns the number of "bad" rows, and a non-zero result stops the pipeline. They compare row counts between layers, look for events without a product, verify the purchase sum between `staging` and `core`, allowed event types, no non-positive prices in `core`, and that a purchase event never has a `NULL` price.
- **Metrics** (`sql/metrics/`): numbers written to the log on every run (duplicates removed, products with multiple attribute versions, events without a session, carts without a price).

Examples of findings this produced:

- Product attributes are not stable: in the full month 11,666 products have multiple attribute versions, of which 136 have a genuine conflict. For `core.products` the "latest non-empty value" rule was chosen.
- The catalog was probably being populated during data collection: a product's price and brand may appear only after its first event.
- 32% of events have no `category_code` and 13.7% no `brand`, so category and brand breakdowns require caution.
- 100,529 completely identical rows (about 0.15%) were removed, 10 events without a session were removed, and zero prices were replaced with `NULL`.

## Repository structure

```
├── README.md
├── etl/
│   └── run_etl.py          # pipeline: raw → staging → core → metrics → checks
├── sql/
│   ├── 01_schemas.sql
│   ├── 02_raw.sql
│   ├── 03_core.sql
│   ├── 04_staging.sql
│   ├── 05_load_core.sql
│   ├── 06_indexes.sql
│   ├── 07_marts_daily_overview.sql
│   ├── 08_marts_user_product_funnel.sql
│   ├── checks/             # quality checks (0 = everything is fine)
│   └── metrics/            # metrics for the log
├── analysis/
│   ├── 01_data_exploration.ipynb
│   ├── 02_stat.ipynb
│   ├── hypothesis_01_traffic_week_comparison.sql
│   ├── hypothesis_02_Cart-to-purchase_conversion.sql
│   ├── hypothesis_03_lowering_the_average_purchase_price.sql
│   ├── user_product_funnel_exploration.sql
│   ├── checks.sql
│   ├── core.events_count.sql
│   ├── core.products_count.sql
│   └── Delete_user_session_IS_NULL.sql
├── dashboard/
│   ├── 1._Traffic_&_revenue.png
│   ├── 2._Smartphone_brands.png
│   ├── 3._Abandoned-cart.png
│   ├── 4._Uplift_scenarios.png
│   ├── E-commerce_Funnel_Where_Revenue_Is_Lost_(REES46,_Nov 2019).twb
│   ├── data/               # Tableau extracts: 01_.csv, 03_.csv, 04_.csv, smartphone_brand_share_daily.csv
│   └── sql/                # extract queries: 01_.sql, 03_.sql, 04_.sql, smartphone_brand_share_daily.sql
├── docs/
│   ├── data_exploration.md
│   ├── analysis_plan.md
│   ├── findings.md
│   └── analysis_log.md     # local only, gitignored
└── .env.example
```

## How to run

1. Install PostgreSQL, create the `ecommerce_funnel` database.
2. Clone the repository and install dependencies: `pip install pandas psycopg2-binary python-dotenv`.
3. Copy `.env.example` to `.env` and specify the connection parameters (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`). The `.env` file is not committed to the repository.
4. Download `2019-Nov.csv` from Kaggle and place it in `data/2019-Nov.csv/2019-Nov.csv`. The `data/` folder is not tracked by git.
5. Run `sql/01_schemas.sql`, `sql/02_raw.sql`, `sql/03_core.sql` in order.
6. Run the pipeline: `python etl/run_etl.py`. The number of rows to load is set by the `ROW_LIMIT` constant at the top of the file (`None` means the whole file; for a quick test, e.g. `1_000_000` will do).
7. After loading, run `sql/06_indexes.sql`.
8. Build the marts: run `sql/07_marts_daily_overview.sql` and `sql/08_marts_user_product_funnel.sql`.
9. Run the analysis queries in `analysis/`; the dashboard extracts are in `dashboard/data/`.

The script can be re-run without duplicating data: each layer is cleared at the start.

**Requirements:** PostgreSQL 17, Python 3, about 29 GB of free disk space (raw 11 GB, staging 7.8 GB, core 9.7 GB with indexes). Roughly 3 hours on an HDD for the full month (sum of separately measured steps).

## Scaling

Execution time per step, seconds (HDD, PostgreSQL 17, Windows):

| Stage | 1M | 5M | Full month (67.5M) |
|---|---:|---:|---:|
| `load_raw` | 13.2 | 64.1 | 922 |
| `04_staging` | 11.5 | 52.4 | 2,767 |
| `05_load_core` | 18.8 | 83.8 | 1,688 |
| metrics | 1.7 | 4.5 | 1,174 |
| checks | 2.6 | 10.7 | 3,779 |

Loading grows almost linearly, while `DISTINCT` in staging and queries with `COUNT(DISTINCT ...)` grow faster than the data on large volumes. Full table sizes, indexes, and conclusions: [`docs/data_exploration.md`](docs/data_exploration.md).

## Limitations

- One month of data, no seasonality.
- No information about traffic sources, marketing, promotions, or inventory.
- No price history: `price` is the price at the time of the event.
- Attributes of early product events are incomplete (the catalog was populated gradually).
- Some steps were measured in separate runs, and an end-to-end run of the committed scripts on the full month has not happened yet.
- Cart tracking changed on Nov 8; the cause of that and of the Nov 14–17 anomaly is unknown.
- The share of abandoned carts is an upper bound (user–product pairs do not see product substitution).
- Effect estimates are upper bounds and need an A/B test.
- Open questions (purchases without a prior cart, sessions with multiple users, and others) are listed in `docs/data_exploration.md`.

## Next steps

- Add traffic-source and marketing data to explain the drop in visitors and size the traffic recommendation.
- Test the abandoned-cart reminder for smartphones with an A/B test (primary metric: purchase within 24 h of the first cart).
- Investigate the category without `category_code` (catalog, prices against the market) and Apple's pricing and availability.
- Run the committed pipeline end-to-end on the full month in one go and update the timings.

## Lessons learned

- Data problems showed up only at scale: conflicting product attributes appeared above 1M rows, and events without a session and carts without a price above 5M. This is why the checks run on every layer.
- Early cuts of the data can mislead: "70% of purchases have no prior cart" in the first 100k rows turned out to be a cart-tracking artifact, not customer behavior.
- Keep a decision log from the start; reconstructing three weeks of decisions afterwards was the hardest part.

## Technologies

SQL (PostgreSQL 17), Python (pandas, psycopg2, python-dotenv), Tableau, Git.

## Plan

- [x] ETL: loading, cleaning, `core` model
- [x] Data quality control and metrics
- [x] Indexes
- [x] Data documentation
- [x] Funnel definition and first analysis
- [x] Finding the cause of the problem by segments
- [x] Statistical verification of differences
- [x] Recommendations with effect estimates
- [x] Tableau dashboard
