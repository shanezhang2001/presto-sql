-- Chapter 12: Distributions, percentiles, and sketches
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: frequency distributions ---

WITH distribution AS (
    SELECT HISTOGRAM(category) AS count_by_category
    FROM events
)
SELECT category, event_count
FROM distribution
CROSS JOIN UNNEST(count_by_category) AS u(category, event_count)
ORDER BY event_count DESC;


-- --- Approximate percentile values ---

SELECT
    APPROX_PERCENTILE(
        metric_value,
        ARRAY[0.50, 0.90, 0.95, 0.99]
    ) AS percentile_values
FROM measurements;


-- --- Find a value's percentile rank with a digest sketch ---
-- QDIGEST_AGG + QUANTILE_AT_VALUE works on both PrestoDB and Trino
-- (TDIGEST_AGG there is PrestoDB-only for QUANTILE_AT_VALUE).

WITH distribution AS (
    SELECT
        QDIGEST_AGG(CAST(metric_value AS DOUBLE)) AS metric_digest
    FROM measurements
    WHERE metric_value IS NOT NULL
)
SELECT
    QUANTILE_AT_VALUE(metric_digest, 250.0)
        AS fraction_at_or_below_250,
    100.0 * QUANTILE_AT_VALUE(metric_digest, 250.0)
        AS percentile_rank_for_250,
    VALUE_AT_QUANTILE(metric_digest, 0.95)
        AS p95_metric_value
FROM distribution;


-- --- Weighted percentiles ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- APPROX_PERCENTILE(
--     metric_value,
--     TRY_CAST(observation_weight AS BIGINT),
--     0.50
-- ) AS weighted_median


-- --- Exact median from a frequency table ---

WITH numbers(num, frequency) AS (
    VALUES (1, 2), (2, 3), (3, 1), (4, 4)
),
ranked AS (
    SELECT
        num,
        frequency,
        SUM(frequency) OVER (ORDER BY num ASC) AS rk_asc,
        SUM(frequency) OVER (ORDER BY num DESC) AS rk_desc
    FROM numbers
)
SELECT ROUND(AVG(num), 1) AS median
FROM ranked
WHERE frequency >= ABS(rk_asc - rk_desc);


-- --- Approximate distinct counts with HyperLogLog ---

-- Store a daily sketch.
-- (DROP TABLE IF EXISTS daily_customer_sketches first if re-running.)
CREATE TABLE daily_customer_sketches AS
SELECT
    ds,
    region,
    CAST(APPROX_SET(customer_id) AS VARBINARY) AS customer_hll
FROM orders
GROUP BY 1, 2;

-- Merge daily sketches into a longer period.
SELECT
    region,
    CARDINALITY(
        MERGE(CAST(customer_hll AS HyperLogLog))
    ) AS approximate_customers
FROM daily_customer_sketches
GROUP BY 1;


-- --- Persist and merge distribution sketches ---

-- Fine-grain storage
-- (fragment/template from the book — not a runnable statement; kept as comment)
-- CAST(TDIGEST_AGG(CAST(metric_value AS DOUBLE)) AS VARBINARY)
--     AS metric_tdigest
--
-- -- Coarser rollup
-- CAST(
--     MERGE(CAST(metric_tdigest AS TDIGEST(DOUBLE)))
--     AS VARBINARY
-- ) AS merged_metric_tdigest
