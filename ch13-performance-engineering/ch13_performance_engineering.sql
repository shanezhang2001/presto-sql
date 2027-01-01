-- Chapter 13: Performance engineering
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Optimize query shape before settings ---


-- --- Table partitions and sub-partitions ---

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id BIGINT,
    customer_id BIGINT,
    order_ts TIMESTAMP,
    region VARCHAR,
    channel VARCHAR,
    status VARCHAR,
    amount DECIMAL(12, 2),
    ds VARCHAR
);
-- Production (Hive/Iceberg): add WITH (partitioned_by = ARRAY['ds'])
-- before the semicolon. The memory catalog in Codespaces/Docker does
-- not support partitioned_by; ds filtering below works the same.

INSERT INTO orders
SELECT
    1, 101, TIMESTAMP '2026-09-15 10:00:00',
    'north', 'web', 'completed', 10.00, '2026-09-15';

SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
GROUP BY 1;


-- --- Sub-partitioning ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- WITH (partitioned_by = ARRAY['ds', 'region'])


-- --- The drawback: partitioning is fixed at creation ---

-- 1. Rename the existing table out of the way.
ALTER TABLE orders RENAME TO orders_old;

-- 2. Recreate with the new partitioning.
CREATE TABLE orders (
    order_id BIGINT,
    customer_id BIGINT,
    order_ts TIMESTAMP,
    region VARCHAR,
    channel VARCHAR,
    status VARCHAR,
    amount DECIMAL(12, 2),
    ds VARCHAR
);
-- Production: WITH (partitioned_by = ARRAY['ds', 'region']) — see note above.

-- 3. Copy the data over, then drop the old table once validated.
INSERT INTO orders
SELECT * FROM orders_old;


-- --- Partition-aware analytics ---

-- Prunes to the last 7 days of partitions.
SELECT ds, COUNT(*) AS order_count
FROM orders
WHERE ds >= '2026-09-08'
GROUP BY 1;


-- --- Late-arriving data: watermark plus lookback ---

-- Daily job: recompute the last 3 partitions to absorb late arrivals.
SELECT ds, region, SUM(amount) AS total_amount
FROM orders
WHERE ds >= DATE_FORMAT(DATE_ADD('day', -3, CURRENT_DATE), '%Y-%m-%d')
    AND ds <= DATE_FORMAT(CURRENT_DATE, '%Y-%m-%d')
GROUP BY 1, 2;


-- --- Retention windows ---

-- Analysis limited to the last 90 days of partitions.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds >= DATE_FORMAT(DATE_ADD('day', -90, CURRENT_DATE), '%Y-%m-%d')
GROUP BY 1;


-- --- Incremental processing ---

-- Today's run: read only today's input, write only today's output.
INSERT INTO daily_region_totals
SELECT '2026-09-15' AS ds, region,
    CAST(SUM(amount) AS DECIMAL(12, 2)) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1, 2;


-- --- Backfill-safe queries ---

-- Overwrite one full partition, never append or partially update.
-- Production: DELETE FROM daily_region_totals WHERE ds = '2026-09-15';
-- Memory catalog does not support DELETE; runnable equivalent —
-- keep every other partition and swap it in:
CREATE TABLE daily_region_totals_kept AS
SELECT * FROM daily_region_totals WHERE ds <> '2026-09-15';
DROP TABLE daily_region_totals;
ALTER TABLE daily_region_totals_kept RENAME TO daily_region_totals;

INSERT INTO daily_region_totals
SELECT '2026-09-15' AS ds, region,
    CAST(SUM(amount) AS DECIMAL(12, 2)) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1, 2;


-- --- Reading query plans ---

EXPLAIN (TYPE DISTRIBUTED)
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1;


-- --- Join design ---


-- --- Diagnose skew before treating it ---

SELECT
    join_key,
    COUNT(*) AS row_count
FROM large_fact
WHERE ds = '2026-09-15'
GROUP BY 1
ORDER BY row_count DESC
LIMIT 100;


-- --- Handle null-key skew in outer joins ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- LEFT JOIN dimension_table d
--     ON NULLIF(f.entity_id, 0) = d.entity_id


-- --- Salt a hot non-null key ---

-- (template from the book — SELECT ... is a placeholder; kept as comment)
-- WITH fact_salted AS (
--     SELECT
--         *,
--         CAST(FLOOR(RANDOM() * 10) AS INTEGER) AS salt
--     FROM large_fact
-- ),
-- dimension_salted AS (
--     SELECT d.*, salt
--     FROM unique_dimension d
--     CROSS JOIN UNNEST(SEQUENCE(0, 9)) AS u(salt)
-- )
-- SELECT ...
-- FROM fact_salted f
-- JOIN dimension_salted d
--     ON f.join_key = d.join_key
--     AND f.salt = d.salt;


-- --- Complex-type performance ---


-- --- Read only the struct fields you use ---

SELECT
    client,
    -- ANY_MATCH lambda: whole column
    COUNT_IF(ANY_MATCH(orders, c -> c.is_on_sale)) AS onsale_orders,
    -- FILTER lambda: whole column
    SUM(CARDINALITY(FILTER(
        COALESCE(orders, ARRAY[]),
        c -> c.unit_price > 100
    ))) AS expensive_items
FROM events
WHERE ds = '2026-11-18'
GROUP BY 1;

-- Presto session property: "pushdown_subfields_from_lambda_enabled": "true"
SELECT
    client,
    -- TRANSFORM, then look for TRUE: same NULL semantics as ANY_MATCH
    COUNT_IF(CONTAINS(TRANSFORM(orders, c -> c.is_on_sale), TRUE)) AS onsale_orders,
    -- TRANSFORM to 1/0 and sum: a NULL price counts 0, just as FILTER drops it
    SUM(REDUCE(
        TRANSFORM(
            COALESCE(orders, ARRAY[]),
            c -> IF(c.unit_price > 100, 1, 0)
        ),
        0, (s, x) -> s + x, s -> s
    )) AS expensive_items
FROM events
WHERE ds = '2026-11-18'
GROUP BY 1;
