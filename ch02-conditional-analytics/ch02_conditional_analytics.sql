-- Chapter 2: Conditional analytics
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: CASE for categories and flags ---

SELECT
    customer_id,
    CASE
        WHEN amount IS NULL THEN 'unknown'
        WHEN amount < 25 THEN 'small'
        WHEN amount < 100 THEN 'medium'
        ELSE 'large'
    END AS order_size
FROM orders;


-- --- Next: multiple metrics in one scan ---

SELECT
    ds,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE channel = 'app') AS app_orders,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount,
    COUNT_IF(amount > 0) AS positive_amount_orders
FROM orders
WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
GROUP BY 1;


-- --- Filter groups with HAVING ---

SELECT
    region,
    SUM(amount) AS total_amount,
    COUNT(*) AS order_count
FROM orders
GROUP BY region
HAVING SUM(amount) > 1000
    AND COUNT(*) > 10;


-- --- Behavioral segmentation with HAVING ---

WITH rides(user_id, pickup_location, dropoff_location) AS (
    VALUES
        (1, 'airport', 'downtown'),
        (1, 'downtown', 'airport'),
        (2, 'airport', 'downtown'),
        (2, 'mall', 'downtown'),
        (3, 'airport', 'suburb')
)
SELECT user_id
FROM rides
GROUP BY 1
HAVING SUM(
    CASE
        WHEN pickup_location = 'airport' OR dropoff_location = 'airport'
        THEN 1 ELSE 0
    END
) = COUNT(*);


-- --- Write safe ratios ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- CAST(SUM(failed_count) AS DOUBLE)
--     / NULLIF(SUM(success_count) + SUM(failed_count), 0)
-- (CAST, not 1.0 *: 1.0 is DECIMAL and decimal division rounds to 1 place)


-- --- Choose a representative value deliberately ---

SELECT
    customer_id,
    MAX_BY(region, update_ts) AS latest_region,
    MAX_BY(order_id, amount, 5) AS five_largest_orders,
    ARRAY_AGG(status ORDER BY order_ts) AS status_history
FROM orders
GROUP BY customer_id;
