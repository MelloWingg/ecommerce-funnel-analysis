# Online Store Funnel Analysis: Where We Lose Customers and What to Do About It

> **Status:** ETL and data quality control are complete. Funnel analysis, the dashboard, and recommendations are in progress (see the "Plan" section).

## Business question

A fictional online store has traffic, but revenue is not growing. The goal of the project: find at which step of the **view → cart → purchase** funnel and in which segments (category, brand, price group, time) the most customers and money are lost, verify statistically that the differences found are not random, and propose concrete actions with an effect estimate.

## Key results

Revenue between the weeks of November 4–10 and 22–28 fell by 5.3%, although traffic did not grow (users −7.6%, sessions −4.8%).

- **Causes:** fewer visitors; a shift in smartphone demand from Apple to cheaper Samsung and Xiaomi brands while model prices stayed unchanged; the drop in the number of purchases is almost entirely in one category without `category_code` (−38%).
- **Where the money is:** smartphones account for 54–55% of the potential value of abandoned carts; +1 pp of their cart → purchase conversion is ≈1% of revenue (upper estimate).
- **Main recommendation:** an abandoned-cart reminder for smartphones, validated with an A/B test; next, Apple prices and availability.
- **Limitations:** one month, no traffic-source or payment-event data, November 14–17 excluded as a data-collection anomaly.

Full findings and the recommendations table: [`docs/findings.md`](docs/findings.md). Log of figures and decisions: [`docs/analysis_log.md`](docs/analysis_log.md).

**Dashboard (Tableau Public):** [ADD LINK]

## Data

- **Source:** Kaggle, [eCommerce behavior data from multi category store](https://www.kaggle.com/datasets/mkechinov/ecommerce-behavior-data-from-multi-category-store) (REES46 Marketing Platform).
- **Period and volume:** November 2019, 67,501,979 events.
- **Event:** product view (`view`), add to cart (`cart`), or purchase (`purchase`).
- **License:** [TO FILL IN: license from the dataset page]

Detailed description of columns, data quirks found, and decisions made: [`docs/data_exploration.md`](docs/data_exploration.md).

## Architecture

```
CSV → [Python: load_raw] → raw.events → [SQL: 04_staging] → staging.events
                                                              ↓
                              core.products + core.events ← [SQL: 05_load_core]
                                                              ↓
                                         checks (sql/checks) + metrics (sql/metrics)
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

- **Checks** (`sql/checks/`): each returns the number of "bad" rows, and a non-zero result stops the pipeline. They compare row counts between layers, look for events without a product, verify the purchase sum between `staging` and `core`, allowed event types, and the absence of non-price values in `core`.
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
├── analysis/               # funnel analysis and statistical tests [to be added]
├── dashboard/              # screenshots and Tableau Public link [to be added]
├── docs/
│   ├── data_exploration.md
│   ├── analysis_plan.md
│   └── findings.md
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

The script can be re-run without duplicating data: each layer is cleared at the start.

## Scaling

Step execution time, seconds (HDD, PostgreSQL 17, Windows):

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
- Open questions (purchases without a prior cart, sessions with multiple users, and others) are listed in `docs/data_exploration.md`.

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
- [ ] Tableau dashboard
