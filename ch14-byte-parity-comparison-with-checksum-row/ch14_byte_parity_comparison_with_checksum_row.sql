-- Chapter 14: Byte-parity comparison with CHECKSUM(ROW(...))
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.

WITH checksums AS (
    SELECT
        'test' AS source,
        COUNT(*) AS row_count,
        CHECKSUM(
            ROW(
                record_id,
                category,
                status,
                metric_value
            )
        ) AS checksum_value
    FROM test_output
    WHERE ds = '2026-09-15'

    UNION ALL

    SELECT
        'production' AS source,
        COUNT(*) AS row_count,
        CHECKSUM(
            ROW(
                record_id,
                category,
                status,
                metric_value
            )
        ) AS checksum_value
    FROM production_output
    WHERE ds = '2026-09-15'
)
SELECT
    MAX(CASE WHEN source = 'test' THEN row_count END)
        AS test_row_count,
    MAX(CASE WHEN source = 'production' THEN row_count END)
        AS production_row_count,
    MAX(CASE WHEN source = 'test' THEN checksum_value END)
        AS test_checksum,
    MAX(CASE WHEN source = 'production' THEN checksum_value END)
        AS production_checksum,
    IF(
        COUNT(DISTINCT row_count) = 1
        AND COUNT(DISTINCT checksum_value) = 1,
        'IDENTICAL',
        'DIFFERENT'
    ) AS comparison_result
FROM checksums;


-- --- Data-quality patterns ---


-- --- Uniqueness checks ---

SELECT order_id, COUNT(*) AS row_count
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
HAVING COUNT(*) > 1
ORDER BY row_count DESC;


-- --- Referential integrity via anti-join ---

SELECT o.order_id, o.customer_id
FROM orders o
WHERE o.ds = '2026-09-15'
    AND NOT EXISTS (
        SELECT 1
        FROM customers c
        WHERE c.customer_id = o.customer_id
            AND c.ds = '2026-09-15'
    );


-- --- Reconciliation funnels ---

SELECT
    'raw' AS stage, COUNT(*) AS row_count
FROM staging_orders WHERE ds = '2026-09-15'
UNION ALL
SELECT 'deduped', COUNT(*) FROM orders WHERE ds = '2026-09-15'
UNION ALL
SELECT 'joined', COUNT(*) FROM orders_enriched WHERE ds = '2026-09-15';


-- --- Null-rate comparisons ---

SELECT
    'test' AS source,
    CAST(COUNT_IF(amount IS NULL) AS DOUBLE) / COUNT(1) AS amount_null_rate,
    CAST(COUNT_IF(customer_id IS NULL) AS DOUBLE) / COUNT(1) AS customer_null_rate
FROM test_output
WHERE ds = '2026-09-15'

UNION ALL

SELECT
    'production',
    CAST(COUNT_IF(amount IS NULL) AS DOUBLE) / COUNT(1),
    CAST(COUNT_IF(customer_id IS NULL) AS DOUBLE) / COUNT(1)
FROM production_output
WHERE ds = '2026-09-15';


-- --- Full-row mismatch diagnosis after a checksum failure ---

SELECT record_id, region, category, status, metric_value
FROM test_output
WHERE ds = '2026-09-15'
EXCEPT
SELECT record_id, region, category, status, metric_value
FROM production_output
WHERE ds = '2026-09-15';

WITH diff_keys AS (
    SELECT record_id
    FROM (
        SELECT record_id, region, category, status, metric_value
        FROM test_output
        WHERE ds = '2026-09-15'
        EXCEPT
        SELECT record_id, region, category, status, metric_value
        FROM production_output
        WHERE ds = '2026-09-15'
    )
),
paired AS (
    SELECT
        t.region AS test_region,
        p.region AS production_region,
        t.category AS test_category,
        p.category AS production_category,
        t.status AS test_status,
        p.status AS production_status,
        t.metric_value AS test_metric,
        p.metric_value AS production_metric
    FROM diff_keys k
    JOIN test_output t
        ON t.record_id = k.record_id
        AND t.ds = '2026-09-15'
    JOIN production_output p
        ON p.record_id = k.record_id
        AND p.ds = '2026-09-15'
)
SELECT
    COUNT_IF(test_region IS DISTINCT FROM production_region)
        AS region_mismatches,
    COUNT_IF(test_category IS DISTINCT FROM production_category)
        AS category_mismatches,
    COUNT_IF(test_status IS DISTINCT FROM production_status)
        AS status_mismatches,
    COUNT_IF(test_metric IS DISTINCT FROM production_metric)
        AS metric_mismatches
FROM paired;

-- Builds on the paired CTE from step 2 (repeated so this runs standalone).
WITH diff_keys AS (
    SELECT record_id
    FROM (
        SELECT record_id, region, category, status, metric_value
        FROM test_output
        WHERE ds = '2026-09-15'
        EXCEPT
        SELECT record_id, region, category, status, metric_value
        FROM production_output
        WHERE ds = '2026-09-15'
    )
),
paired AS (
    SELECT
        t.region AS test_region,
        p.region AS production_region,
        t.category AS test_category,
        p.category AS production_category,
        t.status AS test_status,
        p.status AS production_status,
        t.metric_value AS test_metric,
        p.metric_value AS production_metric
    FROM diff_keys k
    JOIN test_output t
        ON t.record_id = k.record_id
        AND t.ds = '2026-09-15'
    JOIN production_output p
        ON p.record_id = k.record_id
        AND p.ds = '2026-09-15'
)
SELECT test_region, production_region, COUNT(*) AS row_count
FROM paired
WHERE test_region IS DISTINCT FROM production_region
GROUP BY 1, 2
ORDER BY row_count DESC;
