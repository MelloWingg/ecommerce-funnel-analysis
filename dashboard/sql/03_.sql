
WITH base AS (
    SELECT
        analysis_window,
        CASE
            WHEN category_id = 2053013555631882655
                THEN 'Smartphones'
            WHEN category_id = 2053013553559896355
                THEN 'Category without code'
            ELSE 'All other'
        END AS segment,
        has_cart,
        purchased_within_24h,
        avg_price
    FROM marts.user_product_funnel
    WHERE analysis_window IN ('w1', 'w2')
      AND has_cart
      AND cart_eligible_24h
),
daily_revenue AS (
    SELECT
        CASE
            WHEN day::DATE >= DATE '2019-11-08' AND day::DATE < DATE '2019-11-13' THEN 'w1'
			WHEN day::DATE >= DATE '2019-11-18' AND day::DATE < DATE '2019-11-30' THEN 'w2'
        END AS analysis_window,
        SUM(sum_purchase) AS window_revenue
    FROM marts.daily_overview
    WHERE (day::DATE >= DATE '2019-11-08' AND day::DATE < DATE '2019-11-13')
    	OR 
    	(day::DATE >= DATE '2019-11-18' AND day::DATE < DATE '2019-11-30')
    GROUP BY 1
),
segment_stats AS (
    SELECT
        analysis_window,
        segment,
        COUNT(*) AS carts,
        COUNT(*) FILTER (
            WHERE purchased_within_24h
        ) AS purchases_24h,
        COUNT(*) FILTER (
            WHERE NOT purchased_within_24h
        ) AS abandoned_carts,
        COALESCE(
            SUM(avg_price) FILTER (
                WHERE NOT purchased_within_24h
            ),
            0
        ) AS abandoned_value
    FROM base
    GROUP BY
        analysis_window,
        segment
),
overall_stats AS (
    SELECT
        analysis_window,
        COUNT(*) AS carts,
        COUNT(*) FILTER (
            WHERE purchased_within_24h
        ) AS purchases_24h,
        COUNT(*) FILTER (
            WHERE NOT purchased_within_24h
        ) AS abandoned_carts,
        COALESCE(
            SUM(avg_price) FILTER (
                WHERE NOT purchased_within_24h
            ),
            0
        ) AS abandoned_value
    FROM base
    GROUP BY analysis_window
),
segment_metrics AS (
    SELECT
        *,
        purchases_24h::NUMERIC
            / NULLIF(carts, 0) AS conversion_24h,
        abandoned_value
            / NULLIF(abandoned_carts, 0)
            AS avg_abandoned_cart_price,
        abandoned_value
            / NULLIF(
                SUM(abandoned_value) OVER (
                    PARTITION BY analysis_window
                ),
                0
            ) AS abandoned_value_share
    FROM segment_stats
),
overall_metrics AS (
    SELECT
        analysis_window,
        carts,
        purchases_24h,
        abandoned_carts,
        abandoned_value,
        purchases_24h::NUMERIC
            / NULLIF(carts, 0) AS conversion_24h
    FROM overall_stats
),
final_metrics AS (
    SELECT
        analysis_window,
        segment,
        CASE segment
            WHEN 'Smartphones' THEN 1
            WHEN 'Category without code' THEN 2
            WHEN 'All other' THEN 3
        END AS segment_order,
        carts,
        purchases_24h,
        abandoned_carts,
        abandoned_value,
        conversion_24h,
        abandoned_value_share
    FROM segment_metrics
    UNION ALL
    SELECT
        analysis_window,
        'All' AS segment,
        4 AS segment_order,
        carts,
        purchases_24h,
        abandoned_carts,
        abandoned_value,
        conversion_24h,
        NULL::NUMERIC AS abandoned_value_share
    FROM overall_metrics
)
SELECT
    fm.analysis_window,
    CASE fm.analysis_window
        WHEN 'w1' THEN 'Nov 8–13'
        WHEN 'w2' THEN 'Nov 18–30'
    END AS window_label,
    fm.segment,
    fm.segment_order,
    fm.carts,
    fm.purchases_24h,
    fm.abandoned_carts,
    ROUND(fm.conversion_24h * 100, 2)
        AS conversion_pct,
    ROUND(fm.abandoned_value, 2)
        AS abandoned_value,
    ROUND(fm.abandoned_value_share * 100, 2)
        AS abandoned_value_share_pct,
    ROUND(
        fm.abandoned_value
            / NULLIF(fm.abandoned_carts, 0),
        2
    ) AS avg_abandoned_cart_price,
    ROUND(dr.window_revenue, 2)
        AS window_revenue,
    CASE
        WHEN fm.segment = 'Smartphones'
        THEN ROUND(
            fm.carts * 0.01
            * fm.abandoned_value
            / NULLIF(fm.abandoned_carts, 0),
            2
        )
    END AS additional_revenue_1pp,
    CASE
        WHEN fm.segment = 'Smartphones'
        THEN ROUND(
            fm.carts * 0.01
            * fm.abandoned_value
            / NULLIF(fm.abandoned_carts, 0)
            / NULLIF(dr.window_revenue, 0) * 100,
            3
        )
    END AS revenue_share_1pp_pct
FROM final_metrics fm
JOIN daily_revenue dr
    ON fm.analysis_window = dr.analysis_window
ORDER BY
    CASE fm.analysis_window
        WHEN 'w1' THEN 1
        WHEN 'w2' THEN 2
    END,
    fm.segment_order;
