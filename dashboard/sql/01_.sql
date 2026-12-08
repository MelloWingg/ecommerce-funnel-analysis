SELECT
    day,
    unique_users,
    unique_session AS unique_sessions,
    purchase       AS purchases,
    sum_purchase   AS revenue,
    avg_purchase,
    is_excluded,
    CASE WHEN day BETWEEN '2019-11-04' AND '2019-11-10' THEN 'week 4-10'
         WHEN day BETWEEN '2019-11-22' AND '2019-11-28' THEN 'week 22-28'
         ELSE 'other' END AS compare_period
FROM marts.daily_overview
ORDER BY day;
