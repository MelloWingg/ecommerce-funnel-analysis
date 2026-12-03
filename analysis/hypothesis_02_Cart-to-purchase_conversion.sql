-- Preview of the user-product funnel mart.
SELECT *
FROM marts.user_product_funnel
LIMIT 15;

-- Overall cart -> purchase conversion within 24h for each analysis window.
SELECT 
	analysis_window,
	count(*) FILTER (WHERE has_cart AND cart_eligible_24h) AS eligible_carts,
	count(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h) AS purchases_24h,
	round(count(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h)::NUMERIC
		/ NULLIF( count(*) FILTER (WHERE has_cart AND cart_eligible_24h),0) * 100,2 ) AS conversion_24h_pct
FROM marts.user_product_funnel
GROUP BY analysis_window
ORDER BY analysis_window

-- Top-10 categories by cart volume per window, with their 24h conversion.
WITH category_stats AS (
	SELECT 
		analysis_window,
		category_id,
		count(*) FILTER (WHERE has_cart AND cart_eligible_24h) AS carts,
		count(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h) AS purchases_24h,
		round(count(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h)::NUMERIC
			/ NULLIF( count(*) FILTER (WHERE has_cart AND cart_eligible_24h),0) * 100,2 ) AS cart_eligible_24h
	FROM marts.user_product_funnel
	WHERE price_quartile IS NOT NULL 
	GROUP BY analysis_window, category_id
	),
ranked_categories AS (
	SELECT *,
		row_number() OVER (PARTITION BY analysis_window ORDER BY carts DESC ) AS category_rank
	FROM category_stats
	WHERE carts > 0
	)
SELECT
	analysis_window,
	category_rank,
	category_id,
	carts,
	purchases_24h,
	ROUND(purchases_24h::NUMERIC / NULLIF(carts, 0) * 100,2) AS conversion_24h_pct
FROM ranked_categories
WHERE category_rank <= 10
ORDER BY analysis_window, category_rank;

-- Share of eligible carts that have no price (price_quartile IS NULL) — data quality check.
SELECT
    analysis_window,
    COUNT(*) FILTER (
        WHERE has_cart AND cart_eligible_24h
    ) AS total_carts,
    COUNT(*) FILTER (
        WHERE has_cart
          AND cart_eligible_24h
          AND price_quartile IS NULL
    ) AS carts_without_price,
    ROUND(
        COUNT(*) FILTER (
            WHERE has_cart
              AND cart_eligible_24h
              AND price_quartile IS NULL
        )::NUMERIC
        /
        NULLIF(
            COUNT(*) FILTER (
                WHERE has_cart AND cart_eligible_24h
            ),
            0
        ) * 100,
        2
    ) AS missing_price_share_pct
FROM marts.user_product_funnel
GROUP BY analysis_window
ORDER BY analysis_window;

-- Compares 24h conversion of each price quartile and top category against all other carts:
-- difference in pp, 95% CI, abandoned value and sample-size flag.
WITH base AS (
	SELECT 
		analysis_window ,
		user_id ,
		product_id ,
		category_id ,
		price_quartile ,
		purchased_within_24h ,
		avg_price 
	FROM marts.user_product_funnel
	WHERE has_cart AND cart_eligible_24h 
	),
window_totals AS (
	SELECT 
		analysis_window,
		count(*) AS ttl_cart,
		count(*) FILTER (WHERE purchased_within_24h) AS ttl_purchases
	FROM base
	GROUP BY analysis_window
	),
price_stats AS (
	SELECT 
		analysis_window,
		CASE 
			WHEN price_quartile IS NULL THEN 'NULL'
			ELSE 'Q' || price_quartile::text 
		END AS segment ,
		count(*) AS carts,
		count(*) FILTER (WHERE purchased_within_24h) AS purchases,
		COALESCE(sum(avg_price) FILTER (WHERE NOT purchased_within_24h),0 ) AS abandoned_value
	FROM base 
	GROUP BY analysis_window, price_quartile
	),
category_all AS (
	SELECT 
		analysis_window,
		category_id,
		count(*) AS carts,
		count(*) FILTER (WHERE purchased_within_24h) AS purchases,
		COALESCE(sum(avg_price) FILTER (WHERE NOT purchased_within_24h),0 ) AS abandoned_value
	FROM base 
	WHERE category_id IS NOT NULL
	GROUP BY analysis_window, category_id
	),
ranked_categories AS (
	SELECT
		analysis_window,
		category_id,
		ROW_NUMBER() OVER (PARTITION BY analysis_window ORDER BY carts DESC ) AS category_rank
	FROM category_all
	),
top_category_ids AS (
	SELECT
		DISTINCT category_id
	FROM ranked_categories
	WHERE category_rank <= 10 
	),
category_stats AS (
	SELECT 
		w.analysis_window,
		tc.category_id::text AS segment,
		COALESCE(c.carts, 0) AS carts,
		COALESCE(c.purchases, 0) AS purchases,
		COALESCE(c.abandoned_value, 0) AS abandoned_value
	FROM (
		SELECT 
			DISTINCT analysis_window
		FROM base
	) AS w
	CROSS JOIN top_category_ids tc 
	LEFT JOIN category_all c
		ON w.analysis_window = c.analysis_window AND c.category_id = tc.category_id
	),
all_segments AS (
	SELECT
		analysis_window,
		'price_quartile' AS segment_type,
		segment,
		carts,
		purchases,
		abandoned_value
	FROM price_stats
	UNION ALL 
	SELECT 
		analysis_window,
		'category_id' AS segment_type,
		segment,
		carts,
		purchases,
		abandoned_value
	FROM category_stats
	),
comparison AS (
	SELECT 
		s.*,
		wt.ttl_cart - s.carts AS rest_carts,
		wt.ttl_purchases - s.purchases AS rest_purchases
	FROM all_segments s
	JOIN window_totals wt ON s.analysis_window = wt.analysis_window
	),
metrics AS (
	SELECT *,
		purchases::NUMERIC / NULLIF(carts,0) AS p_segment,
		rest_purchases::NUMERIC / NULLIF(rest_carts,0) AS p_rest
	FROM comparison
	),
final_metrics AS (
	SELECT *,
		p_segment - p_rest AS difference,
		SQRT(p_segment * (1 - p_segment) / nullif(carts,0)
		+
		p_rest * (1 - p_rest) / nullif(rest_carts,0)
		) AS se_difference
	FROM metrics
	)
SELECT 
	analysis_window,
	segment_type,
	segment,
	carts,
	purchases AS purchases_24h,
	round(p_segment * 100.0, 2) AS conversion_pct,
	round(p_rest * 100.0, 2) AS rest_conversion_pct,
	round(difference * 100.0, 2) AS difference_pp,
	CASE
		WHEN carts = 0 OR rest_carts = 0 THEN NULL 
		ELSE 
			'[' ||
			round((difference - 1.96 * se_difference)* 100.0, 2)::text ||
			';' ||
			ROUND((difference + 1.96 * se_difference) * 100.0, 2)::TEXT ||
			 ']'
	END AS difference_ci_95,
	round(abandoned_value, 2) AS abandoned_value,
	CASE
		WHEN carts < 10000 THEN 'недостатньо даних'
		ELSE 'достатньо даних'
	END AS sample_status
FROM final_metrics
ORDER BY 
	segment_type,
	CASE
		WHEN segment = 'NULL' THEN 5
		WHEN segment LIKE 'Q%' THEN substring(segment FROM 2)::INTEGER
		ELSE 0
	END,
	segment,
	analysis_window;

-- Price-quartile conversion after excluding the two extreme categories
-- (smartphones and the cheap category without category_code) — sensitivity check.
SELECT 
	analysis_window,
	price_quartile ,
	COUNT(*) FILTER (WHERE has_cart AND cart_eligible_24h) AS carts,
	COUNT(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h) AS purchases_24h,
	ROUND(COUNT(*) FILTER (WHERE has_cart AND cart_eligible_24h AND purchased_within_24h)::NUMERIC
        /
        NULLIF(COUNT(*) FILTER (WHERE has_cart AND cart_eligible_24h),0) * 100,2
    ) AS conversion_24h_pct
FROM marts.user_product_funnel
WHERE price_quartile IS NOT NULL
  AND category_id NOT IN (
      2053013553559896355,
      2053013555631882655)
GROUP BY analysis_window, price_quartile
ORDER BY analysis_window, price_quartile;

-- Catalog completeness of category 2053013553559896355:
-- share of products missing category_code and brand.
SELECT
    COUNT(DISTINCT product_id) AS total_products,
    COUNT(DISTINCT product_id) FILTER (WHERE category_code IS NULL OR TRIM(category_code) = ''
    ) AS missing_category_code,
    ROUND(COUNT(DISTINCT product_id) FILTER (WHERE category_code IS NULL OR TRIM(category_code) = '')::NUMERIC
        / 
        NULLIF(COUNT(DISTINCT product_id), 0) * 100,2
    ) AS missing_category_code_pct,
    COUNT(DISTINCT product_id) FILTER (WHERE brand IS NULL OR TRIM(brand) = ''
    ) AS missing_brand,
    ROUND(COUNT(DISTINCT product_id) FILTER (WHERE brand IS NULL OR TRIM(brand) = '')::NUMERIC
        / 
        NULLIF(COUNT(DISTINCT product_id), 0) * 100,2
    ) AS missing_brand_pct
FROM core.products
WHERE category_id = 2053013553559896355;

-- Top-5 brands by product count in category 2053013553559896355.
SELECT
    brand,
    COUNT(DISTINCT product_id) AS products_count,
    ROUND(COUNT(DISTINCT product_id)::NUMERIC / 
    SUM(COUNT(DISTINCT product_id)) OVER () * 100,2
    ) AS share_pct
FROM core.products
WHERE category_id = 2053013553559896355
  AND brand IS NOT NULL
  AND TRIM(brand) <> ''
GROUP BY brand
ORDER BY products_count DESC
LIMIT 5;

-- Preview of the daily overview mart.
SELECT *
FROM marts.daily_overview 
LIMIT 5;

-- Estimates extra revenue if cart -> purchase conversion in the two key categories
-- improves by +1/+2/+5 pp, based on the value of abandoned carts.
WITH daily_revenue AS (
	SELECT 
		CASE 
			WHEN day::DATE >= DATE '2019-11-08' AND day::DATE < DATE '2019-11-13'
				THEN 'w1'
			WHEN day::DATE >= DATE '2019-11-18' AND day::DATE < DATE '2019-11-30'
				THEN 'w2'
		END AS analysis_window,
		SUM(sum_purchase) AS window_revenue
	FROM marts.daily_overview 
	WHERE is_excluded = FALSE AND 
		((day::DATE >= DATE '2019-11-08' AND day::DATE < DATE '2019-11-13')
		OR (day::DATE >= DATE '2019-11-18' AND day::DATE < DATE '2019-12-30'))
	GROUP BY analysis_window
	),
segment_stats AS (
    SELECT
        analysis_window,
        CASE
            WHEN category_id = 2053013555631882655
                THEN 'smartphones'
            WHEN category_id = 2053013553559896355
                THEN 'cheap_category'
        END AS segment,
        COUNT(*) FILTER (
            WHERE has_cart AND cart_eligible_24h
        ) AS carts,
        COUNT(*) FILTER (
            WHERE has_cart
              AND cart_eligible_24h
              AND purchased_within_24h
        ) AS purchases_24h,
        COALESCE(
            SUM(avg_price) FILTER (
                WHERE has_cart
                  AND cart_eligible_24h
                  AND NOT purchased_within_24h
            ),
            0
        ) AS abandoned_value
    FROM marts.user_product_funnel
    WHERE analysis_window IN ('w1', 'w2')
      AND category_id IN (
          2053013555631882655,
          2053013553559896355
      )
    GROUP BY
        analysis_window,
        category_id
	),
segment_metrics AS (
    SELECT
        *,
        carts - purchases_24h AS abandoned_carts,
        abandoned_value
            / NULLIF(carts - purchases_24h, 0)
            AS avg_abandoned_cart_price
    FROM segment_stats
	),
scenarios AS (
    SELECT *
    FROM (
        VALUES
            ('+1 pp', 0.01::NUMERIC),
            ('+2 pp', 0.02::NUMERIC),
            ('+5 pp', 0.05::NUMERIC)
    ) AS s(uplift_scenario, uplift)
	)
SELECT
    sm.analysis_window,
    sm.segment,
    sm.carts,
    sm.purchases_24h,
    sm.abandoned_carts,
    ROUND(sm.abandoned_value, 2) AS abandoned_value,
    ROUND(sm.avg_abandoned_cart_price, 2)
        AS avg_abandoned_cart_price,
    sc.uplift_scenario,
    ROUND(
        sm.carts * sc.uplift * sm.avg_abandoned_cart_price,
        2
    ) AS additional_revenue,
    ROUND(dr.window_revenue, 2) AS window_revenue,
    ROUND(
        sm.carts * sc.uplift * sm.avg_abandoned_cart_price
        / NULLIF(dr.window_revenue, 0) * 100,
        3
    ) AS revenue_share_pct
FROM segment_metrics sm
JOIN daily_revenue dr
    ON sm.analysis_window = dr.analysis_window
CROSS JOIN scenarios sc
ORDER BY
    sm.analysis_window,
    sm.segment,
    sc.uplift;
