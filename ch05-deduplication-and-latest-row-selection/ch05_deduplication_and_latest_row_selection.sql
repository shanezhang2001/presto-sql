-- Chapter 5: Deduplication and latest-row selection
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: diagnose duplicates before removing them ---

SELECT order_id, COUNT(*) AS row_count
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
HAVING COUNT(*) > 1
ORDER BY row_count DESC;


-- --- Deterministic ROW_NUMBER() for latest-row-per-key ---

WITH raw_orders(order_id, update_ts, amount) AS (
    VALUES
        (1, TIMESTAMP '2026-09-15 10:00:00', 10.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 12.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 99.0),
        (2, TIMESTAMP '2026-09-15 09:00:00', 20.0)
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY update_ts DESC, amount DESC
        ) AS rn
    FROM raw_orders
)
SELECT order_id, update_ts, amount
FROM ranked
WHERE rn = 1
ORDER BY order_id;


-- --- MAX_BY: the simpler arg-max ---

WITH raw_orders(order_id, update_ts, amount) AS (
    VALUES
        (1, TIMESTAMP '2026-09-15 10:00:00', 10.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 12.0),
        (2, TIMESTAMP '2026-09-15 09:00:00', 20.0)
)
SELECT
    order_id,
    MAX_BY(amount, update_ts) AS latest_amount
FROM raw_orders
GROUP BY 1;


-- --- Dedupe before joining to prevent fan-out ---

WITH unique_customers AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY update_ts DESC
            ) AS rn
        FROM customers
        WHERE ds = '2026-09-15'
    )
    WHERE rn = 1
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN unique_customers c
    ON o.customer_id = c.customer_id;


-- --- Idempotent pipeline pattern ---

WITH latest AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY order_id
                ORDER BY update_ts DESC
            ) AS rn
        FROM staging_orders
        WHERE ds = '2026-09-15'
    )
    WHERE rn = 1
)
INSERT INTO orders (order_id, customer_id, order_ts, region, channel, status, amount, ds)
SELECT order_id, customer_id, order_ts, region, channel, status, amount, ds
FROM latest;
