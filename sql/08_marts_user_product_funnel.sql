DROP TABLE IF EXISTS marts.user_product_funnel;

CREATE TABLE marts.user_product_funnel AS
WITH filtered_events  AS (	
	SELECT
		user_id ,
		product_id ,
		event_type ,
		event_time ,
		price,
		CASE 
			WHEN (event_time >= TIMESTAMPTZ '2019-11-08 00:00:00+00' AND event_time < TIMESTAMPTZ '2019-11-14 00:00:00+00')
				THEN 'w1'
			WHEN (event_time >= TIMESTAMPTZ '2019-11-18 00:00:00+00' AND event_time < TIMESTAMPTZ '2019-12-01 00:00:00+00')
				THEN 'w2'
		END AS analysis_window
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
		analysis_window,
		bool_or(event_type = 'view') AS has_view,
		bool_or(event_type = 'cart') AS has_cart,
		bool_or(event_type = 'purchase') AS has_purchase,
		min(event_time) FILTER (WHERE event_type = 'view') AS first_view,
		min(event_time) FILTER (WHERE event_type = 'cart') AS first_cart,
		min(event_time) FILTER (WHERE event_type = 'purchase') AS first_purchase
	FROM filtered_events
	GROUP BY user_id, product_id, analysis_window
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
	)
SELECT
	up.user_id,
	up.product_id ,
	analysis_window,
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
	COALESCE(up.first_purchase > up.first_cart
		AND up.first_purchase <= up.first_cart + INTERVAL '24 hours', FALSE) AS purchased_within_24h,
	COALESCE(up.first_cart <= CASE up.analysis_window
		WHEN 'w1' THEN TIMESTAMPTZ '2019-11-13 00:00:00+00'
		WHEN 'w2' THEN TIMESTAMPTZ '2019-11-30 00:00:00+00'
	END, FALSE) AS cart_eligible_24h,
	p.category_id ,
	p.brand ,
	pq.avg_price ,
	pq.price_quartile 
FROM user_product up
LEFT JOIN core.products p ON up.product_id = p.product_id 
LEFT JOIN product_quartiles pq ON up.product_id  = pq.product_id;

