-- Chapter 8: Dimensional modeling: staging, dim, fact, and dashboard tables
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: four layers, one direction ---


-- --- Staging tables: the raw landing zone ---

WITH staging_orders(order_id, raw_amount, raw_ds) AS (
    VALUES
        (1, '10.50', '2026-09-15'),
        (2, 'N/A',   '2026-09-15'),
        (3, '7.25',  '2026-15-09')
)
SELECT
    order_id,
    raw_amount,
    raw_ds,
    TRY_CAST(raw_amount AS DECIMAL(10,2)) AS amount,
    TRY_CAST(raw_ds AS DATE) AS ds
FROM staging_orders
WHERE TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NULL
   OR TRY_CAST(raw_ds AS DATE) IS NULL;


-- --- Dimension tables: describe the world ---

WITH dim_customer(customer_key, customer_id, segment, effective_date, end_date, is_current) AS (
    VALUES
        (101, 'C-1', 'consumer', DATE '2026-01-01', DATE '2026-08-31', false),
        (102, 'C-1', 'business', DATE '2026-09-01', DATE '9999-12-31', true),
        (103, 'C-2', 'consumer', DATE '2026-01-01', DATE '9999-12-31', true)
)
SELECT customer_key, customer_id, segment, effective_date, end_date, is_current
FROM dim_customer
ORDER BY customer_key;


-- --- Fact tables: events at a declared grain ---

WITH dim_customer(customer_key, customer_id, segment) AS (
    VALUES
        (101, 'C-1', 'consumer'),
        (103, 'C-2', 'consumer')
),
dim_product(product_key, product_id, category) AS (
    VALUES
        (201, 'P-1', 'books'),
        (202, 'P-2', 'games')
),
fact_order_line(order_line_id, customer_key, product_key, quantity, amount) AS (
    VALUES
        (1001, 101, 201, 2, 20.0),
        (1002, 101, 202, 1, 15.0),
        (1003, 103, 201, 3, 30.0)
)
SELECT
    c.segment,
    p.category,
    SUM(f.quantity) AS total_quantity,
    SUM(f.amount) AS total_amount
FROM fact_order_line f
JOIN dim_customer c ON f.customer_key = c.customer_key
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY 1, 2
ORDER BY 1, 2;


-- --- Dashboard tables: pre-aggregated for BI ---


-- --- GROUPING SETS: one dash table, every rollup level ---

WITH fact_order_line(order_line_id, region, order_month, amount) AS (
    VALUES
        (1, 'west', '2026-08', 10.0),
        (2, 'west', '2026-08', 20.0),
        (3, 'west', '2026-09', 30.0),
        (4, 'east', '2026-09', 40.0),
        (5, NULL,   '2026-09', 50.0)
)
SELECT
    region,
    order_month,
    GROUPING(region) AS region_rolled_up,
    GROUPING(order_month) AS month_rolled_up,
    CASE
        WHEN GROUPING(region) = 0 AND GROUPING(order_month) = 0 THEN 'region x month'
        WHEN GROUPING(region) = 0 THEN 'region only'
        WHEN GROUPING(order_month) = 0 THEN 'month only'
        ELSE 'grand total'
    END AS rollup_level,
    COUNT(*) AS line_count,
    SUM(amount) AS total_amount
FROM fact_order_line
GROUP BY GROUPING SETS (
    (region, order_month),
    (region),
    (order_month),
    ()
)
ORDER BY region_rolled_up, month_rolled_up, region, order_month;

-- CREATE TABLE dash_orders_rollup ... WITH (partitioned_by = ARRAY['ds'])
-- AS <the grouping-sets query above>, ds = '<load date>'

-- What the "revenue by region" chart runs: no scan of the fact, no GROUP BY.
SELECT region, total_amount
FROM dash_orders_rollup
WHERE ds = '2026-09-18'
  AND rollup_level = 'region only'
  AND region_rolled_up = 0
ORDER BY total_amount DESC;


-- --- User activity state table ---

SELECT
    user_id,
    CASE
        WHEN first_seen_date = DATE '2026-09-18' THEN 'new'
        WHEN last_seen_date = DATE '2026-09-18'
            AND COALESCE(previous_seen_date, DATE '0001-01-01')
                < DATE '2026-09-17' THEN 'returning'
        WHEN last_seen_date = DATE '2026-09-18' THEN 'active'
        ELSE 'churned'
    END AS user_state
FROM user_activity
WHERE asof_date = DATE '2026-09-18';

WITH snapshot(asof_date, user_id, first_seen_date, last_seen_date, previous_seen_date) AS (
    VALUES
        (DATE '2026-09-17', 1, DATE '2026-09-10', DATE '2026-09-17', DATE '2026-09-16'),
        (DATE '2026-09-17', 2, DATE '2026-09-15', DATE '2026-09-15', DATE '2026-09-14'),
        (DATE '2026-09-17', 3, DATE '2026-09-12', DATE '2026-09-15', DATE '2026-09-14')
),
activity_log(activity_date, user_id) AS (
    VALUES
        (DATE '2026-09-18', 1),
        (DATE '2026-09-18', 3),
        (DATE '2026-09-18', 4)
)
SELECT
    DATE '2026-09-18' AS asof_date,
    COALESCE(s.user_id, l.user_id) AS user_id,
    CASE
        WHEN s.user_id IS NULL THEN l.activity_date
        ELSE s.first_seen_date
    END AS first_seen_date,
    CASE
        WHEN l.user_id IS NULL THEN s.last_seen_date
        ELSE l.activity_date
    END AS last_seen_date,
    CASE
        WHEN l.user_id IS NOT NULL THEN s.last_seen_date
        ELSE s.previous_seen_date
    END AS previous_seen_date
FROM snapshot s
FULL OUTER JOIN activity_log l
    ON s.user_id = l.user_id
ORDER BY 2;


-- --- Checklist before you ship the model ---
