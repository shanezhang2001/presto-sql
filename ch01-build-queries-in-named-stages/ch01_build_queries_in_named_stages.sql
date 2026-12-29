-- Chapter 1: Build queries in named stages
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.

WITH filtered_orders AS (
    SELECT
        order_id,
        customer_id,
        order_ts,
        amount
    FROM orders
    WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
        AND status = 'completed'
),
customer_daily AS (
    SELECT
        customer_id,
        DATE(order_ts) AS order_date,
        SUM(amount) AS daily_amount
    FROM filtered_orders
    GROUP BY 1, 2
)
SELECT *
FROM customer_daily;


-- --- How CTEs work ---

WITH filtered_orders AS (
    SELECT order_id, customer_id, amount
    FROM orders
    WHERE ds = '2026-09-15'
        AND status = 'completed'
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount
    FROM filtered_orders
    GROUP BY 1
)
SELECT *
FROM per_customer
ORDER BY total_amount DESC;


-- --- Worked example ---

WITH completed(order_id, customer_id, amount) AS (
    VALUES
        (1, 101, 10.0),
        (2, 102, 20.0),
        (3, 101, 30.0)
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount
    FROM completed
    GROUP BY 1
)
SELECT customer_id, total_amount
FROM per_customer
ORDER BY customer_id;


-- --- Start small with VALUES ---

WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'north', 'web', 10.0),
        (2, 'north', 'app', 20.0),
        (3, 'south', 'web', 15.0)
)
SELECT *
FROM orders;
