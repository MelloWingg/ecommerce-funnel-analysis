WITH daily_revenue AS (
    SELECT
        CASE
            WHEN day::DATE >= DATE '2019-11-08'
             AND day::DATE < DATE '2019-11-13'
                THEN 'w1'
            WHEN day::DATE >= DATE '2019-11-18'
             AND day::DATE < DATE '2019-11-30'
                THEN 'w2'
        END AS analysis_window,
        SUM(sum_purchase) AS window_revenue
    FROM marts.daily_overview
    WHERE is_excluded = FALSE
      AND (
          (
              day::DATE >= DATE '2019-11-08'
              AND day::DATE < DATE '2019-11-13'
          )
          OR
          (
              day::DATE >= DATE '2019-11-18'
              AND day::DATE < DATE '2019-11-30'
          )
      )
    GROUP BY 1
),
segment_stats AS (
    SELECT
        analysis_window,
        CASE
            WHEN category_id = 2053013555631882655
                THEN 'Smartphones'
            WHEN category_id = 2053013553559896355
                THEN 'Category without code'
        END AS segment,
        COUNT(*) AS carts,
        COUNT(*) FILTER (
            WHERE purchased_within_24h
        ) AS purchases_24h,
        COUNT(*) FILTER (
            WHERE purchased_within_24h IS FALSE
        ) AS abandoned_carts,
        COALESCE(
            SUM(avg_price) FILTER (
                WHERE purchased_within_24h IS FALSE
            ),
            0
        ) AS abandoned_value
    FROM marts.user_product_funnel
    WHERE analysis_window IN ('w1', 'w2')
      AND category_id IN (
          2053013555631882655,
          2053013553559896355
      )
      AND has_cart
      AND cart_eligible_24h
    GROUP BY
        analysis_window,
        category_id
),
segment_metrics AS (
    SELECT
        *,
        abandoned_value
            / NULLIF(abandoned_carts, 0)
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
    CASE sm.analysis_window
        WHEN 'w1' THEN 'Nov 8–13'
        WHEN 'w2' THEN 'Nov 18–30'
    END AS window_label,
    sm.segment,
    sm.carts,
    sm.purchases_24h,
    sm.abandoned_carts,
    ROUND(sm.abandoned_value, 2)
        AS abandoned_value,
    ROUND(sm.avg_abandoned_cart_price, 2)
        AS avg_abandoned_cart_price,
    sc.uplift_scenario,
    sc.uplift,
    ROUND(
        sm.carts
        * sc.uplift
        * sm.avg_abandoned_cart_price,
        2
    ) AS additional_revenue,
    ROUND(dr.window_revenue, 2)
        AS window_revenue,
    ROUND(
        sm.carts
        * sc.uplift
        * sm.avg_abandoned_cart_price
        / NULLIF(dr.window_revenue, 0)
        * 100,
        3
    ) AS revenue_share_pct
FROM segment_metrics sm
JOIN daily_revenue dr
    ON sm.analysis_window = dr.analysis_window
CROSS JOIN scenarios sc
ORDER BY
    CASE sm.analysis_window
        WHEN 'w1' THEN 1
        WHEN 'w2' THEN 2
    END,
    CASE sm.segment
        WHEN 'Smartphones' THEN 1
        WHEN 'Category without code' THEN 2
    END,
    sc.uplift;
