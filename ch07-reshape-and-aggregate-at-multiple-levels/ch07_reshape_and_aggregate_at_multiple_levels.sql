-- Chapter 7: Reshape and aggregate at multiple levels
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: pivot with conditional aggregation ---

SELECT
    customer_id,
    SUM(amount) FILTER (WHERE channel = 'web') AS web_amount,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount
FROM orders
GROUP BY 1;


-- --- Unpivot columns into rows ---

WITH metrics AS (
    SELECT 10.0 AS web_amount, 20.0 AS app_amount
)
SELECT metric_name, metric_value
FROM metrics
CROSS JOIN UNNEST(
    ARRAY['web_amount', 'app_amount'],
    ARRAY[web_amount, app_amount]
) AS u(metric_name, metric_value);


-- --- GROUPING SETS for subtotals in one scan ---

SELECT
    region,
    channel,
    SUM(amount) AS total_amount,
    GROUPING(region, channel) AS grouping_bitmap
FROM orders
GROUP BY GROUPING SETS (
    (region, channel),
    (region),
    (channel),
    ()
);


-- --- ROLLUP and CUBE ---

WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'west', 'app', 100),
        (2, 'west', 'web', 200),
        (3, 'east', 'app', 300)
)
SELECT region, channel, SUM(amount) AS total_amount
FROM orders
GROUP BY ROLLUP(region, channel)
ORDER BY region NULLS LAST, channel NULLS LAST;


-- --- Two one-line aggregation tricks ---

WITH customers(customer_id, age, has_card) AS (
    VALUES
        (1, 17, 1),
        (2, 25, 1),
        (3, 19, 0),
        (4, 31, 1),
        (5, 16, 1)
)
SELECT
    AVG(CASE WHEN age < 20 AND has_card = 1 THEN 1 ELSE 0 END)
        AS young_carded_share
FROM customers;

WITH accounts(acct_id, customer_id, overdraft_flag) AS (
    VALUES
        (1, 101, 0),
        (2, 101, 1),
        (3, 102, 0),
        (4, 102, 0)
)
SELECT
    customer_id,
    MAX(overdraft_flag) AS ever_overdraft
FROM accounts
GROUP BY 1;
