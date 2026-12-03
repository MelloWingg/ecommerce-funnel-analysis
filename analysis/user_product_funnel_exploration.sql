-- Sanity check after the build: number of user-product pairs per funnel_group in each analysis window.
SELECT analysis_window, funnel_group, COUNT(*) AS pairs
FROM marts.user_product_funnel
GROUP BY analysis_window, funnel_group
ORDER BY analysis_window, funnel_group;

-- Single-day prototype (2019-11-20): rebuilds the funnel and counts event-order anomalies 
-- — carts without view, cart before view, purchase before cart.
WITH filtered_events  AS (
	SELECT
		user_id ,
		product_id ,
		event_type ,
		event_time ,
		price 
	FROM core.events 
	WHERE event_time >= TIMESTAMPTZ '2019-11-20 00:00:00+00'
		AND event_time < TIMESTAMPTZ '2019-11-21 00:00:00+00'
	--(event_time >= TIMESTAMPTZ '2019-11-08 00:00:00+00'
		--	AND event_time < TIMESTAMPTZ '2019-11-14 00:00:00+00')
		--OR
		--(event_time >= TIMESTAMPTZ '2019-11-18 00:00:00+00'
			--AND event_time < TIMESTAMPTZ '2019-12-01 00:00:00+00'))
	),
user_product AS (
	SELECT
		user_id,
		product_id,
		bool_or(event_type = 'view') AS has_view,
		bool_or(event_type = 'cart') AS has_cart,
		bool_or(event_type = 'purchase') AS has_purchase,
		min(event_time) FILTER (WHERE event_type = 'view') AS first_view,
		min(event_time) FILTER (WHERE event_type = 'cart') AS first_cart,
		min(event_time) FILTER (WHERE event_type = 'purchase') AS first_purchase
	FROM filtered_events
	GROUP BY user_id, product_id
	),
product_prices AS (
	SELECT 
		product_id,
		avg(price)::NUMERIC AS avg_price
	FROM filtered_events
	GROUP BY product_id
	),
product_quartiles AS (
	SELECT
		product_id,
		avg_price,
		NTILE(4) OVER (ORDER BY avg_price) AS price_quartile
	FROM product_prices
	WHERE avg_price IS NOT NULL
	),
t AS (
	SELECT
		up.user_id,
		up.product_id ,
		up.has_view ,
		up.has_cart ,
		up.has_purchase ,
		up.first_view,
		up.first_cart ,
		up.first_purchase ,
		CASE
	        WHEN up.has_purchase AND up.has_cart
	            THEN 'purchase_with_cart'
	        WHEN up.has_purchase AND NOT up.has_cart
	            THEN 'purchase_without_cart'
	        WHEN up.has_cart AND NOT up.has_purchase
	            THEN 'abandoned_cart'
	        WHEN up.has_view AND NOT up.has_cart AND NOT up.has_purchase
	            THEN 'view_only'
	        ELSE 'other'
	    END AS funnel_group,
	    COALESCE(up.first_cart < up.first_view, FALSE)
	        AS cart_before_view,
	    COALESCE(up.first_purchase < up.first_cart, FALSE)
	        AS purchase_before_cart,
		(up.has_cart AND NOT up.has_view) AS cart_without_view,
		p.category_id ,
		p.brand ,
		pq.avg_price ,
		pq.price_quartile 
	FROM user_product up
	LEFT JOIN core.products p ON up.product_id = p.product_id 
	LEFT JOIN product_quartiles pq ON up.product_id  = pq.product_id
	)
SELECT funnel_group,
       COUNT(*) AS pairs,
       COUNT(*) FILTER (WHERE cart_without_view) AS cart_without_view,
       COUNT(*) FILTER (WHERE cart_before_view) AS cart_before_view,
       COUNT(*) FILTER (WHERE purchase_before_cart) AS purchase_before_cart
FROM t 
GROUP BY funnel_group
ORDER BY funnel_group;

-- Same single-day prototype: time from first cart to first purchase (p50/p90/p95/p99) for pairs 
-- that bought after adding to cart.
WITH filtered_events  AS (
	SELECT
		user_id ,
		product_id ,
		event_type ,
		event_time ,
		price 
	FROM core.events 
	WHERE ((event_time >= TIMESTAMPTZ '2019-11-08 00:00:00+00'
			AND event_time < TIMESTAMPTZ '2019-11-14 00:00:00+00')
		OR
		(event_time >= TIMESTAMPTZ '2019-11-18 00:00:00+00'
			AND event_time < TIMESTAMPTZ '2019-12-01 00:00:00+00'))
	),
user_product AS (
	SELECT
		user_id,
		product_id,
		bool_or(event_type = 'view') AS has_view,
		bool_or(event_type = 'cart') AS has_cart,
		bool_or(event_type = 'purchase') AS has_purchase,
		min(event_time) FILTER (WHERE event_type = 'view') AS first_view,
		min(event_time) FILTER (WHERE event_type = 'cart') AS first_cart,
		min(event_time) FILTER (WHERE event_type = 'purchase') AS first_purchase
	FROM filtered_events
	GROUP BY user_id, product_id
	),
product_prices AS (
	SELECT 
		product_id,
		avg(price)::NUMERIC AS avg_price
	FROM filtered_events
	GROUP BY product_id
	),
product_quartiles AS (
	SELECT
		product_id,
		avg_price,
		NTILE(4) OVER (ORDER BY avg_price) AS price_quartile
	FROM product_prices
	WHERE avg_price IS NOT NULL
	),
t AS (
	SELECT
		up.user_id,
		up.product_id ,
		up.has_view ,
		up.has_cart ,
		up.has_purchase ,
		up.first_view,
		up.first_cart ,
		up.first_purchase ,
		CASE
	        WHEN up.has_purchase AND up.has_cart
	            THEN 'purchase_with_cart'
	        WHEN up.has_purchase AND NOT up.has_cart
	            THEN 'purchase_without_cart'
	        WHEN up.has_cart AND NOT up.has_purchase
	            THEN 'abandoned_cart'
	        WHEN up.has_view AND NOT up.has_cart AND NOT up.has_purchase
	            THEN 'view_only'
	        ELSE 'other'
	    END AS funnel_group,
	    COALESCE(up.first_cart < up.first_view, FALSE)
	        AS cart_before_view,
	    COALESCE(up.first_purchase < up.first_cart, FALSE)
	        AS purchase_before_cart,
		(up.has_cart AND NOT up.has_view) AS cart_without_view,
		p.category_id ,
		p.brand ,
		pq.avg_price ,
		pq.price_quartile 
	FROM user_product up
	LEFT JOIN core.products p ON up.product_id = p.product_id 
	LEFT JOIN product_quartiles pq ON up.product_id  = pq.product_id
	),
purchase_durations AS (
    SELECT
        first_purchase - first_cart AS time_to_purchase
    FROM t
    WHERE funnel_group = 'purchase_with_cart'
      AND first_cart IS NOT NULL
      AND first_purchase IS NOT NULL
      AND first_purchase >= first_cart
)
SELECT
    COUNT(*) AS valid_pairs,
    percentile_cont(0.50)
        WITHIN GROUP (ORDER BY time_to_purchase) AS p50,
    percentile_cont(0.90)
        WITHIN GROUP (ORDER BY time_to_purchase) AS p90,
    percentile_cont(0.95)
        WITHIN GROUP (ORDER BY time_to_purchase) AS p95,
    percentile_cont(0.99)
        WITHIN GROUP (ORDER BY time_to_purchase) AS p99
FROM purchase_durations;

-- Cart -> purchase delay for carts created on 2019-11-20 and tracked through 
-- 27 Nov: same day / 1 day / 2-7 days / no purchase; justifies the 24h conversion window.
WITH events_20_27 AS (
    SELECT
        user_id,
        product_id,
        event_type,
        event_time
    FROM core.events
    WHERE event_time >= TIMESTAMPTZ '2019-11-20 00:00:00+00'
      AND event_time <  TIMESTAMPTZ '2019-11-28 00:00:00+00'
      AND event_type IN ('cart', 'purchase')
      AND user_id IS NOT NULL
      AND product_id IS NOT NULL
),
first_cart AS (
    SELECT
        user_id,
        product_id,
        MIN(event_time) AS first_cart
    FROM events_20_27
    WHERE event_type = 'cart'
    GROUP BY user_id, product_id
),
first_purchase_after_cart AS (
    SELECT
        c.user_id,
        c.product_id,
        c.first_cart,
        MIN(e.event_time) AS first_purchase
    FROM first_cart c
    LEFT JOIN events_20_27 e
        ON c.user_id = e.user_id
       AND c.product_id = e.product_id
       AND e.event_type = 'purchase'
       AND e.event_time > c.first_cart
    GROUP BY
        c.user_id,
        c.product_id,
        c.first_cart
),
classified AS (
    SELECT
        user_id,
        product_id,
        first_cart,
        first_purchase,
        CASE
            WHEN first_purchase IS NULL
                THEN 'no_purchase'
            WHEN first_purchase::DATE = first_cart::DATE
                THEN '0_same_day'
            WHEN first_purchase::DATE - first_cart::DATE = 1
                THEN '1_day'
            ELSE '2_7_days'
        END AS purchase_delay
    FROM first_purchase_after_cart
    WHERE first_cart >= TIMESTAMPTZ '2019-11-20 00:00:00+00'
      AND first_cart <  TIMESTAMPTZ '2019-11-21 00:00:00+00'
)
SELECT
    purchase_delay,
    COUNT(*) AS pairs,
    ROUND(
        COUNT(*)::NUMERIC
        / SUM(COUNT(*)) OVER () * 100,
        2
    ) AS share_pct
FROM classified
GROUP BY purchase_delay
ORDER BY
    CASE purchase_delay
        WHEN '0_same_day' THEN 1
        WHEN '1_day' THEN 2
        WHEN '2_7_days' THEN 3
        WHEN 'no_purchase' THEN 4
    END;
