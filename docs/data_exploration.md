# 1. About the dataset

## 1.1. General information

The project is built on a dataset of user events from an e-commerce platform for November 2019.

The dataset contains information about user interactions with products: views, add-to-cart actions, and purchases. Each row corresponds to a separate event.

- **Period:** November 2019.
- **Number of records:** 67,501,979 rows.
- **Number of main event types:** `view`, `cart`, `purchase`.
- **Source data format:** CSV.
- **Source:** "eCommerce behavior data from multi category store" (REES46 Marketing Platform), https://www.kaggle.com/datasets/mkechinov/ecommerce-behavior-data-from-multi-category-store.

## 1.2. Data structure

The source dataset contains the following columns:

| Column | Description | Entity |
|---|---|---|
| `event_time` | Date and time when the event occurred | Event |
| `event_type` | Type of activity: view, add to cart, or purchase | Event |
| `product_id` | Unique product identifier | Product |
| `category_id` | Product category identifier | Product |
| `category_code` | Product category name | Product |
| `brand` | Product brand name | Product |
| `price` | Product price at the time of the event | Event / product attribute |
| `user_id` | User identifier | User |
| `user_session` | User session identifier | Session |

It is important to distinguish event attributes from reference attributes. For example, `event_type` and `event_time` describe a specific action, while `brand` and `category_code` characterize the product. At the same time, the price may change or appear during the data collection period, so it should not be treated as a stable product attribute without additional verification.

# 2. Pipeline and data model

## 2.1. Processing architecture

A three-layer architecture is used for data processing:

`raw → staging → core`

**Raw**

The initial layer where the loaded data is stored without significant transformations. It is used as the source for further processing and makes it possible to re-run the ETL process.

**Staging**

An intermediate layer for cleaning and preparing data. At this stage the following are performed:
- data type validation and casting;
- handling of invalid values;
- replacement of zero prices with `NULL`;
- duplicate removal.

**Core**

The final layer with prepared tables intended for further analysis.

It contains two main tables:

- `core.events` — information about user events, including time, event type, product, user, and session.
- `core.products` — a product reference table with their attributes.

## 2.2. Why two tables were used

The main analytical unit of the project is the event of a user interacting with a product. Therefore, the `events` table stores the action history, and `products` stores product attributes.

Separate user and session tables were not created, because at this stage of the analysis the `user_id` and `user_session` identifiers in the events table are sufficient. This also avoids creating additional entities without a specific analytical need.

# 3. Data specifics and decisions made

During the study of the source data and the full dataset, specifics were identified that affect data quality and the interpretation of results.

The table below shows results for the full month unless stated otherwise.

| Specifics | Scale | Decision | Why |
|---|---|---|---|
| Zero price | 63 `view` events in the initial sample; 187,987 `NULL` values in the full month | Zero prices replaced with `NULL` | Zero is not a valid product price and can distort the average price and revenue metrics |
| Carts without a price | 4,309 `cart` events without a price | Values left as `NULL` | A missing price is no reason to substitute an assumed value |
| Missing `brand` | 9,215,009 events, approximately 13.7% | Gaps left as `NULL` | Missing brand information cannot be reliably recovered for all products |
| Missing `category_code` | 21,871,423 events, approximately 32% | Gaps left as `NULL` | A missing category cannot be determined without an additional reliable source |
| Duplicates | 100,529 rows in the full month, approximately 0.15%; 27 in the initial sample | Duplicates removed at the `staging` stage | Duplicate records can lead to double-counting of events and distorted metrics |
| Events without a session | 10 `cart` events without `user_session` in the full month | Events removed | Without a session identifier these events cannot be correctly attributed to a user session; the reason for the missing value is unknown |
| Products with multiple attribute versions | 11,666 products with multiple attribute combinations | The last non-empty value rule was used to build the reference table | Product attributes may be filled in gradually or change during data collection |
| Genuine attribute conflicts | 136 products with confirmed conflicts | The last non-empty value rule was used | For a single product, different non-empty attribute values occur, so a single value must be determined for the reference table |
| Sessions with multiple users | 3 cases in the initial sample; full month — [ADD DATA] | [CLARIFY AFTER THE FULL COUNT] | This situation may indicate an anomaly in the source data or a peculiarity of how session identifiers are generated |

### 3.1. Zero prices

In the initial sample, 63 `view` events with a zero price were found. Such values were replaced with `NULL`.

In the full dataset, the number of missing prices is 187,987. This figure includes values that were originally zero and were replaced with `NULL` after cleaning.

### 3.2. Products with multiple attribute versions

While checking the full dataset, 11,666 products were found for which several combinations of attribute values exist.

This number includes both the gradual filling of missing values and genuine conflicts, when one product has several different non-empty attribute values.

Of these, 136 products have confirmed conflicts.

The last non-empty value rule was applied to build the `core.products` table. This makes it possible to use the most recent available product information without replacing it with empty values.

The share of events and revenue associated with these 136 conflicting products has not been calculated yet.

### 3.3. Carts without a price

In the full dataset, 4,309 `cart` events were found in which the product price is missing.

An additional check established:
- for 1,383 events, the product price appears in later records;
- 55 products have no recorded price at all;
- the remaining cases have not been classified yet.

Importantly, when checking for the appearance of a price, the presence of any `view` event with a filled price was used as a sign that the price had become available. Therefore, the resulting estimate is approximate and does not guarantee that the price was available at the exact moment the product was added to the cart.

### 3.4. Category without `category_code`

Category `2053013553559896355` has no `category_code` in any of its 11,129 products (100%); `brand` is missing in only 5.2% of them. The top-5 brands (`nokian`, `yokohama`, `continental`, `michelin`, `triangle`) look like tire manufacturers — an assumption based on names that should be confirmed on specific products.

This is not a "junk" part of the catalog but a coherent group of products with real brands that simply were not assigned a code. If these are indeed tires, low conversion looks plausible: a product bought in sets and compared between sellers. But this is a behavioral hypothesis; the data do not prove it.

# 4. Scaling and performance

To verify the ability to process the full dataset, the ETL process was tested on different data volumes.

## 4.1. Execution time

Results of a full run on the dataset of 67,501,979 rows:

| Stage | Execution time |
|---|---:|
| `load_raw` | 922 s |
| `04_staging` | 2,767 s |
| `05_load_core` | 1,688 s |
| Metrics calculation | 1,174 s |
| Data quality checks | 3,779 s |
| **Total time of stages (measured in separate runs)** | **10,330 s** |

The total time is approximately 2 hours 52 minutes.

## 4.2. Test results at different volumes

| Stage | 1M | 5M | Full month |
|---|---|---|---|
| load_raw | 13.2 | 64.1 | 922 |
| 04_staging | 11.5 | 52.4 | 2,767 |
| 05_load_core | 18.8 | 83.8 | 1,688 |
| metrics | 1.7 | 4.5 | 1,174 |
| checks | 2.6 | 10.7 | 3,779 |
| Total | 47.8 | 215.5 | 10,330 |

The full month is 13.5 times larger than 5M, and the time grew as follows: load_raw ×14.4 (almost linear), 05_load_core ×20, 04_staging ×53, metrics ×261, checks ×353. That is, `DISTINCT` and queries with `COUNT(DISTINCT ...)` and grouping on an HDD scale worse than linearly.

## 4.3. Table sizes in PostgreSQL

After the full load, the physical size of the main tables must be recorded.

Results:

| Table | Size |
|---|---|
| `raw.events` | 11 GB |
| `staging.events` | 7,761 MB |
| `core.events` | 9,735 MB |
| `core.products` | 15 MB |

`pg_total_relation_size()` takes into account the table size, its indexes, and TOAST data.

## 4.4. Indexes

To optimize subsequent analytical queries, a separate index-creation stage is provided (`06_indexes.sql`).

- Index creation time: 1,322 s.
- Indexes created: idx_events_product_id, idx_events_user_session, idx_events_user_id, idx_events_event_time.
- Change in query performance after indexing: [ADD DATA IF A COMPARISON WAS MADE].

# 5. Open questions and limitations

During the study, several questions were identified that require additional verification.

### 5.1. Sessions with multiple users

In the initial sample, three sessions associated with two different `user_id` values were found.

For the full dataset, it is necessary to determine:
- the number of such sessions;
- the overall share of anomalous sessions;
- the number of events they cover.

[ADD RESULTS AFTER CHECKING THE FULL MONTH.]

### 5.2. Purchases without a prior add to cart

In the initial sample, 69.62% of purchases had no preceding `cart` event for the same user and product.

This figure cannot be considered final, because the sample covers only part of the month. Some preceding `cart` events may have occurred before the start of the sample.

To verify, it is necessary to calculate the share of purchases without a prior cart on the full month, and also to analyze how it changes depending on the date.

[ADD RESULTS AFTER RUNNING THE SQL QUERY.]

### 5.3. Purchase to add-to-cart ratio

The initial study found more `purchase` events (1,422) than `cart` events (1,089).

It is necessary to check whether this specific persists on the full dataset, and also to investigate possible causes:
- purchases without a preceding `cart` event;
- truncation of history at the start of the period;
- other specifics of event collection.

[ADD THE NUMBER OF `cart` AND `purchase` EVENTS FOR THE FULL MONTH AND THE CHECK RESULTS.]

### 5.4. Unknown reasons for a missing price

For some `cart` events without a price, it was not possible to determine whether the price had been available earlier or whether the product had any price at all within the observation period.

In addition, checking for the appearance of a price via `view` events is approximate, so the results require careful interpretation.

### 5.5. Observation period limitations

The dataset covers one calendar month. This limits the ability to analyze long-term user behavior, repeat purchases, and complete customer lifecycles.

Individual metrics also depend on whether the required event was recorded within the observation period.

# 6. Appendix: initial sample study

Before processing the full dataset, an initial analysis of a small sample of approximately 100 thousand rows was conducted. Its purpose was to understand the data structure, check the relationships between entities, and identify potential quality issues.

All results in this section relate only to the initial sample, not the full month.

## 6.1. Number of unique entities

| Metric | Value |
|---|---:|
| Unique products (`product_id`) | 20,675 |
| Unique users (`user_id`) | 20,778 |
| Unique sessions (`user_session`) | 24,889 |

## 6.2. Number of events per session

- Average number of events per session: 4.02.
- Number of sessions consisting of only one event: 9,522.

This indicates that a significant number of sessions in the sample contain only one recorded interaction.

## 6.3. Relationship between users and sessions

During the check, three sessions associated with two different users were found.

Users with multiple sessions were also found.

Examples of sessions with multiple users:

| `user_session` | Number of users |
|---|---:|
| `12e26d31-741d-417c-8c84-05691a459df6` | 2 |
| `7ada9013-8fff-433a-9158-77e86ef9b34b` | 2 |
| `de17f9c9-a05e-4437-bf7f-941072782b7d` | 2 |

Having multiple sessions for one user is expected behavior, since one user may return to the platform at different times.

Instead, sessions with multiple `user_id` values require additional verification.

## 6.4. Sample time range

After converting `event_time` to a date format, the following values were obtained:

- **Minimum time:** `2019-11-01 00:00:00+00:00`.
- **Maximum time:** `2019-11-01 03:52:45+00:00`.

Thus, the initial sample covers only the first hours of November 1, 2019.

Because of the short observation period, the user behavior metrics from this sample cannot be extrapolated to the whole month.

## 6.5. Stability of product attributes

In the initial sample, checking `price`, `brand`, and `category_code` showed that for a single `product_id` these attributes had stable values.

However, this pattern did not hold on the full dataset. Further research found products with multiple attribute versions, gradual filling of gaps, and genuine conflicts.

Therefore, the results of the initial sample cannot be used as confirmation that product attributes are constant throughout the month.

## 6.6. Column classification

During the initial analysis, the columns were distributed by entity:

| Column | What it describes |
|---|---|
| `event_time` | Time when the event occurred |
| `event_type` | Type of user action |
| `product_id` | Product identifier |
| `category_id` | Category identifier |
| `category_code` | Category name |
| `brand` | Product brand |
| `price` | Product price recorded in the event |
| `user_id` | User identifier |
| `user_session` | Session identifier |

---

**Note:** the results of the initial study were used to form hypotheses and determine the directions of data cleaning. Final processing decisions were made after checking the full dataset.
