
-- Daily smartphone purchase share by brand group.
-- Excludes Nov 14-17 from calculations but keeps these dates as NULL in the output.

WITH daily_brand_purchases AS (
    SELECT
        DATE_TRUNC('day', e.event_time AT TIME ZONE 'UTC')::date AS day,
        CASE
            WHEN LOWER(p.brand) = 'apple' THEN 'Apple'
            WHEN LOWER(p.brand) = 'samsung' THEN 'Samsung'
            WHEN LOWER(p.brand) = 'xiaomi' THEN 'Xiaomi'
            ELSE 'Other'
        END AS brand_group,
        COUNT(*) AS purchases
    FROM core.events e
    JOIN core.products p
        ON e.product_id = p.product_id
    WHERE p.category_id = '2053013555631882655'
        AND e.event_type = 'purchase'
        AND e.event_time >= TIMESTAMPTZ '2019-11-01 00:00:00+00'
        AND e.event_time < TIMESTAMPTZ '2019-12-01 00:00:00+00'
        AND (
            (e.event_time AT TIME ZONE 'UTC')::date
            NOT BETWEEN DATE '2019-11-14' AND DATE '2019-11-17'
        )
    GROUP BY 1, 2
),
daily_shares AS (
    SELECT
        day,
        brand_group,
        purchases,
        purchases::NUMERIC
            / SUM(purchases) OVER (PARTITION BY day) AS share
    FROM daily_brand_purchases
),
calendar AS (
    SELECT
        GENERATE_SERIES(
            DATE '2019-11-01',
            DATE '2019-11-30',
            INTERVAL '1 day'
        )::date AS day
),
brand_groups AS (
    SELECT UNNEST(
        ARRAY['Apple', 'Samsung', 'Xiaomi', 'Other']
    ) AS brand_group
)
SELECT
    c.day,
    bg.brand_group,
    ds.purchases,
    ds.share
FROM calendar c
CROSS JOIN brand_groups bg
LEFT JOIN daily_shares ds
    ON c.day = ds.day
    AND bg.brand_group = ds.brand_group
ORDER BY c.day, bg.brand_group;
