-- Chapter 0: Recap: the SELECT statement
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Recap: what a table is ---


-- --- Recap: basic data types ---


-- --- Recap: basic table join ---

WITH orders(order_id, customer_id, amount) AS (
    VALUES (1, 101, 10.00), (2, 102, 20.00), (3, 103, 30.00)
),
customers(customer_id, name) AS (
    VALUES (101, 'Ann'), (102, 'Bo')
)
SELECT o.order_id, c.name, o.amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY 1;


-- --- Recap: basic aggregate and scalar functions ---

WITH scores(user_id, score) AS (
    VALUES (1, 80), (2, NULL), (3, 90)
)
SELECT
    COUNT(*) AS n_rows,              -- counts rows, NULLs included
    COUNT(score) AS n_scores,        -- counts non-NULL values only
    COUNT(DISTINCT score) AS n_unique,
    SUM(score) AS total,
    AVG(score) AS avg_score,         -- ignores the NULL
    MIN(score) AS min_score,
    MAX(score) AS max_score
FROM scores;

WITH scores(user_id, score, bonus) AS (
    VALUES (1, 80, 5), (2, NULL, 10), (3, 90, NULL)
)
SELECT
    user_id,
    COALESCE(score, 0) AS score_filled,      -- first non-NULL wins
    NULLIF(score, 0) AS score_no_zero,       -- NULL when score = 0
    GREATEST(score, 70) AS floor_70,
    LEAST(COALESCE(bonus, 0), 8) AS bonus_capped,
    IF(score IS NULL, 'missing', 'present') AS score_status,
    CASE
        WHEN score >= 90 THEN 'A'
        WHEN score >= 80 THEN 'B'
        ELSE 'C'
    END AS grade
FROM scores
ORDER BY 1;


-- --- Recap: count variants ---

WITH t(a, b) AS (
    VALUES ('x', 1), ('x', 1), ('y', 2), (NULL, 3)
)
SELECT
    COUNT(1) AS n_rows,                                  -- = COUNT(*): every row
    COUNT(a) AS n_a,                                    -- non-NULL values of a
    COUNT(DISTINCT a) AS n_unique_a,                    -- distinct non-NULL values
    COUNT(DISTINCT CONCAT(a, '-', CAST(b AS VARCHAR))) AS n_unique_pairs
FROM t;


-- --- Recap: basic string functions ---

SELECT
    LOWER('North') AS lower_name,            -- 'north'
    UPPER('web') AS upper_channel,           -- 'WEB'
    LENGTH('hello') AS len,                  -- 5
    TRIM('  padded  ') AS trimmed,           -- 'padded'
    SUBSTR('2026-09-15', 1, 7) AS ym,        -- '2026-09'
    REPLACE('a-b-c', '-', '/') AS slashed,   -- 'a/b/c'
    CONCAT('a', '-', 'b') AS joined;         -- 'a-b'


-- --- Recap: basic date functions ---

SELECT
    DATE '2026-09-15' AS d,
    DATE_ADD('day', 7, DATE '2026-09-15') AS plus_7_days,
    DATE_DIFF('day', DATE '2026-09-01', DATE '2026-09-15') AS days_between,
    DATE_TRUNC('month', TIMESTAMP '2026-09-15 10:30:00') AS month_start,
    YEAR(DATE '2026-09-15') AS yr,
    MONTH(DATE '2026-09-15') AS mo,
    DAY_OF_WEEK(DATE '2026-09-15') AS dow;      -- ISO: Monday = 1


-- --- Recap: cast between types ---

SELECT
    CAST('42' AS INTEGER) AS str_to_int,        -- 42
    CAST(42 AS VARCHAR) AS int_to_str,          -- '42'
    CAST('2026-09-15' AS DATE) AS str_to_date,  -- 2026-09-15
    TRY_CAST('abc' AS INTEGER) AS safe_cast;    -- NULL, no error


-- --- Recap: 7-day moving average ---

WITH daily_revenue(ds, revenue) AS (
    VALUES
        (DATE '2026-09-08', 100.0),
        (DATE '2026-09-09', 120.0),
        (DATE '2026-09-10', 110.0),
        (DATE '2026-09-11', 130.0),
        (DATE '2026-09-12', 90.0),
        (DATE '2026-09-13', 140.0),
        (DATE '2026-09-14', 150.0),
        (DATE '2026-09-15', 160.0)
)
SELECT
    ds,
    revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY ds
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS revenue_7d_avg
FROM daily_revenue
ORDER BY 1;


-- --- Start here: write order versus execution order ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- SELECT ...      -- 5
-- FROM ...        -- 1
-- WHERE ...       -- 2
-- GROUP BY ...    -- 3
-- HAVING ...      -- 4
-- ORDER BY ...    -- 6
-- LIMIT ...       -- 7


-- --- Why execution order matters: aliases ---

-- Fails (intentional example, kept as comment): total_amount is not visible to WHERE.
-- SELECT region, SUM(amount) AS total_amount
-- FROM orders
-- WHERE total_amount > 20
-- GROUP BY 1;

-- Works: ORDER BY sees the SELECT alias.
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
ORDER BY total_amount DESC;


-- --- Column aliases and positional references ---

SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
ORDER BY 2 DESC;


-- --- WHERE versus HAVING ---

SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'          -- keep only this date's rows
GROUP BY 1
HAVING SUM(amount) > 1000;       -- keep only regions above 1000


-- --- LIMIT is for exploration ---

SELECT order_id, customer_id, amount
FROM orders
WHERE ds = '2026-09-15'
ORDER BY order_ts DESC
LIMIT 100;


-- --- Queries without FROM ---

SELECT 2 * 3 AS product;

WITH sales(order_id, amount) AS (
    VALUES
        (1, 10.0),
        (2, 20.0),
        (3, 30.0)
)
SELECT
    (SELECT AVG(amount) FROM sales)
        / (SELECT MAX(amount) FROM sales) AS avg_to_max_ratio;


-- --- Worked example ---

WITH orders(order_id, region, status, amount) AS (
    VALUES
        (1, 'north', 'completed', 10.0),
        (2, 'north', 'completed', 40.0),
        (3, 'south', 'pending', 25.0),
        (4, 'south', 'completed', 30.0)
)
SELECT
    region AS sales_region,
    SUM(amount) AS total_amount
FROM orders
WHERE status = 'completed'
GROUP BY 1
HAVING SUM(amount) > 20
ORDER BY 2 DESC
LIMIT 5;


-- --- Recap: DDL — create, insert, delete, alter ---

-- 1. Definition only: declare the columns, pick ds as the partition key.
-- Production (Hive/Iceberg): add WITH (partitioned_by = ARRAY['ds']).
-- Codespaces/Docker memory catalog does not support partitioned_by,
-- so the runnable form below omits it; ds filtering works the same.
CREATE TABLE orders_daily (
    order_id BIGINT,
    customer_id BIGINT,
    amount DECIMAL(12, 2),
    ds VARCHAR
);

-- 2. CTAS: create from a query — copies the query's shape and its data.
CREATE TABLE orders_backfill AS
SELECT order_id, customer_id, amount, ds
FROM orders_staging
WHERE ds = '2026-09-15';

-- 3. Same shape, no data: filter everything out.
CREATE TABLE orders_empty AS
SELECT * FROM orders_daily WHERE 1 = 0;

INSERT INTO orders_daily
SELECT order_id, customer_id, amount, ds
FROM orders_staging
WHERE ds = '2026-09-16';

-- Production: DELETE FROM orders_daily WHERE ds = '2026-09-16';
-- Memory catalog does not support DELETE; runnable equivalent keeps
-- the surviving rows in a new table (then swap names in production).
CREATE TABLE orders_daily_kept AS
SELECT * FROM orders_daily WHERE ds <> '2026-09-16';

ALTER TABLE orders_daily RENAME TO orders_daily_old;
-- Production: ALTER TABLE orders_daily_old ADD COLUMN channel VARCHAR;
--             ALTER TABLE orders_daily_old RENAME COLUMN channel TO sales_channel;
-- Memory catalog does not support ADD/RENAME COLUMN on PrestoDB;
-- runnable equivalents rebuild with the new column shape:
CREATE TABLE orders_daily_v2 AS
SELECT *, CAST(NULL AS VARCHAR) AS channel FROM orders_daily_old;

CREATE TABLE orders_daily_v3 AS
SELECT order_id, customer_id, amount, ds, channel AS sales_channel
FROM orders_daily_v2;
-- Production: ALTER TABLE orders_daily_old DROP COLUMN sales_channel;
-- Memory catalog does not support DROP COLUMN; runnable equivalent
-- projects only the columns to keep:
CREATE TABLE orders_daily_final AS
SELECT order_id, customer_id, amount, ds FROM orders_daily_v3;


-- --- Recap: partition keys — ds, ts, and cardinality ---


-- --- Recap: join fan-out rules ---

WITH left_t(id, val) AS (
    VALUES (1, 'a'), (1, 'b'), (2, 'c')     -- id = 1 repeats on the left
),
right_unique(id, tag) AS (
    VALUES (1, 'x'), (2, 'y')                -- unique on id
)
SELECT l.id, l.val, r.tag
FROM left_t l
LEFT JOIN right_unique r ON l.id = r.id
ORDER BY 1, 2;

WITH left_t(id, val) AS (
    VALUES (1, 'a'), (2, 'b')
),
right_dup(id, tag) AS (
    VALUES (1, 'x'), (1, 'y'), (2, 'z')     -- id = 1 repeats on the right
)
SELECT l.id, l.val, r.tag
FROM left_t l
INNER JOIN right_dup r ON l.id = r.id
ORDER BY 1, 2, 3;

WITH left_t(id, val) AS (
    VALUES (1, 'a'), (2, 'b')
),
right_dup(id, tag) AS (
    VALUES (1, 'x'), (1, 'y'), (2, 'z')
),
right_dedup AS (
    SELECT id, MAX(tag) AS tag
    FROM right_dup
    GROUP BY 1
)
SELECT l.id, l.val, r.tag
FROM left_t l
LEFT JOIN right_dedup r ON l.id = r.id
ORDER BY 1, 2;


-- --- Recap: arrays — unnest, nulls, and transform ---

WITH events(user_id, tags) AS (
    VALUES
        (1, ARRAY['a', 'b']),
        (2, CAST(ARRAY[] AS ARRAY<VARCHAR>)),
        (3, CAST(NULL AS ARRAY<VARCHAR>))
)
SELECT user_id, tag
FROM events
CROSS JOIN UNNEST(tags) AS u(tag)
ORDER BY 1, 2;

WITH events(user_id, tags) AS (
    VALUES
        (1, ARRAY['a', 'b']),
        (2, CAST(ARRAY[] AS ARRAY<VARCHAR>)),
        (3, CAST(NULL AS ARRAY<VARCHAR>))
)
SELECT user_id, tag
FROM events
CROSS JOIN UNNEST(COALESCE(tags, ARRAY[CAST(NULL AS VARCHAR)])) AS u(tag)
ORDER BY 1, 2;

WITH line_items(order_id, items) AS (
    VALUES (
        1,
        CAST(
            ARRAY[
                ROW('apple', 2, 1.50),
                ROW('banana', 5, 0.60)
            ]
            AS ARRAY<ROW(name VARCHAR, qty INTEGER, amount DOUBLE)>
        )
    )
)
SELECT
    order_id,
    TRANSFORM(items, item -> item.name) AS item_names,
    TRANSFORM(items, item -> item.qty * item.amount) AS line_totals
FROM line_items;


-- --- Recap: distinct and approximations ---

-- These two return the same rows.
SELECT DISTINCT region, channel FROM orders;
SELECT region, channel FROM orders GROUP BY 1, 2;

SELECT
    APPROX_DISTINCT(customer_id) AS approx_customers,
    APPROX_PERCENTILE(amount, 0.5) AS approx_median_amount
FROM orders;
