-- Appendix B answer key — Presto SQL for Business Analytics
-- Run the three 00-setup scripts first (Codespaces: prestodb/presto +
-- presto-cli --catalog memory --schema default), then this file.
-- Every statement below was executed on PrestoDB 0.300, memory catalog
-- (see VERIFICATION.md). Production-only forms are kept in comments
-- with a runnable memory-catalog equivalent next to them.

-- Answer 0.1
WITH orders(region, amount) AS (
    VALUES ('west', 10.0), ('west', 60.0), ('east', 30.0)
)
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
HAVING SUM(amount) > 50;

-- Answer 0.2
WITH amounts(amount) AS (
    VALUES (15.0), (25.0), (50.0), (10.0)
)
SELECT
    (SELECT AVG(amount) FROM amounts)
        / (SELECT MAX(amount) FROM amounts) AS avg_to_max_ratio;

-- Answer 1.1
WITH orders(order_id, customer_id, status, amount) AS (
    VALUES
        (1, 101, 'completed', 10.0),
        (2, 102, 'pending',   20.0),
        (3, 101, 'completed', 30.0)
),
filtered AS (
    SELECT * FROM orders WHERE status = 'completed'
)
SELECT customer_id, SUM(amount) AS total_amount
FROM filtered
GROUP BY 1
ORDER BY 1;

-- Answer 1.2
WITH orders(customer_id, amount) AS (
    VALUES (101, 10.0), (102, 20.0), (101, 30.0)
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount FROM orders GROUP BY 1
),
filtered AS (
    SELECT customer_id FROM per_customer WHERE total_amount > 30
)
SELECT customer_id FROM filtered ORDER BY 1;

-- Answer 2.1
WITH orders(order_id, ds, channel) AS (
    VALUES
        (1, '2026-09-15', 'web'),
        (2, '2026-09-15', 'app'),
        (3, '2026-09-15', 'app'),
        (4, '2026-09-16', 'web')
)
SELECT
    ds,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE channel = 'app') AS app_orders
FROM orders
GROUP BY 1
ORDER BY 1;

-- Answer 2.2
WITH rides(user_id, pickup) AS (
    VALUES
        (1, 'downtown'), (1, 'downtown'),
        (2, 'downtown'), (2, 'mall'),
        (3, 'mall')
)
SELECT user_id
FROM rides
GROUP BY 1
HAVING SUM(CASE WHEN pickup = 'downtown' THEN 1 ELSE 0 END) = COUNT(*)
ORDER BY 1;

-- Answer 3.1
-- Query A (predicate in ON): every left row survives.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (102, 'silver'), (103, 'gold')
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id AND c.segment = 'silver';

-- Answer 3.1
-- Query B (predicate in WHERE): the join result is filtered, dropping unmatched rows.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (102, 'silver'), (103, 'gold')
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.segment = 'silver';

-- Answer 3.2
WITH test(region, n) AS (
    VALUES ('west', 10), ('east', 20)
),
prod(region, n) AS (
    VALUES ('west', 10), ('north', 5)
)
SELECT
    COALESCE(t.region, p.region) AS region,
    COALESCE(t.n, 0) AS test_count,
    COALESCE(p.n, 0) AS prod_count
FROM test t
FULL OUTER JOIN prod p ON t.region = p.region
ORDER BY 1;

-- Answer 4.1
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102)
),
blocklist(customer_id) AS (
    VALUES (101), (NULL)
)
SELECT order_id
FROM orders o
WHERE NOT EXISTS (
    SELECT 1 FROM blocklist b WHERE b.customer_id = o.customer_id
);

-- Answer 4.2
WITH t(id, amount) AS (
    VALUES (1, 10.0), (2, NULL), (3, 30.0), (4, 40.0)
)
SELECT
    COUNT(1) AS rows_total,
    COUNT(amount) AS amounts_present,
    CAST(COUNT(amount) AS DOUBLE) / COUNT(1) AS present_fraction
FROM t;

-- Answer 5.1
WITH raw(order_id, update_ts, amount) AS (
    VALUES
        (1, TIMESTAMP '2026-09-15 09:00:00', 10.0),
        (1, TIMESTAMP '2026-09-15 11:00:00', 20.0),
        (1, TIMESTAMP '2026-09-15 11:00:00', 15.0),
        (2, TIMESTAMP '2026-09-15 10:00:00', 5.0)
)
SELECT order_id, update_ts, amount
FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY update_ts DESC, amount DESC
        ) AS rn
    FROM raw
)
WHERE rn = 1
ORDER BY 1;

-- Answer 5.2
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102)
),
customers(customer_id, segment, update_ts) AS (
    VALUES
        (101, 'old',  TIMESTAMP '2026-09-01 00:00:00'),
        (101, 'new',  TIMESTAMP '2026-09-10 00:00:00'),
        (102, 'base', TIMESTAMP '2026-09-05 00:00:00')
),
unique_customers AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id ORDER BY update_ts DESC
            ) AS rn
        FROM customers
    )
    WHERE rn = 1
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN unique_customers c ON o.customer_id = c.customer_id
ORDER BY 1;

-- Answer 6.1
WITH t(day, amount) AS (VALUES (1, 10.0), (2, 20.0), (3, 30.0))
SELECT
    day,
    LAST_VALUE(amount) OVER (
        ORDER BY day
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS last_amount
FROM t
ORDER BY day;

-- Answer 6.2
WITH activity(user_id, activity_date) AS (
    VALUES
        (1, DATE '2026-09-01'),
        (1, DATE '2026-09-02'),
        (1, DATE '2026-09-04'),
        (2, DATE '2026-09-03'),
        (2, DATE '2026-09-04')
),
numbered AS (
    SELECT
        user_id,
        activity_date,
        DATE_DIFF('day', DATE '2026-09-01', activity_date)
            - ROW_NUMBER() OVER (
                PARTITION BY user_id ORDER BY activity_date
              ) AS island_id
    FROM activity
)
SELECT
    user_id,
    MIN(activity_date) AS streak_start,
    MAX(activity_date) AS streak_end,
    COUNT(*) AS streak_days
FROM numbered
GROUP BY 1, island_id
ORDER BY 1, 2;

-- Answer 7.1
WITH orders(customer_id, channel, amount) AS (
    VALUES
        (101, 'web', 10.0),
        (101, 'app', 20.0),
        (102, 'web', 5.0)
)
SELECT
    customer_id,
    SUM(amount) FILTER (WHERE channel = 'web') AS web_amount,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount
FROM orders
GROUP BY 1
ORDER BY 1;

-- Answer 7.2
WITH sales(region, amount) AS (
    VALUES ('west', 10.0), ('west', 20.0), ('east', 30.0)
)
SELECT
    region,
    SUM(amount) AS total_amount,
    CASE WHEN GROUPING(region) = 1 THEN 'grand total' ELSE 'region' END AS level
FROM sales
GROUP BY GROUPING SETS ((region), ())
ORDER BY level DESC, region;

-- Answer 8.1
WITH staging(order_id, raw_amount, raw_ds) AS (
    VALUES
        (1, '12.50', '2026-09-15'),
        (2, 'free',  '2026-09-15'),
        (3, '9.99',  '15-09-2026'),
        (4, '3.00',  '2026-09-16')
)
SELECT order_id, raw_amount, raw_ds
FROM staging
WHERE TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NULL
   OR TRY_CAST(raw_ds AS DATE) IS NULL
ORDER BY 1;

-- Answer 8.2
WITH balances(customer_id, month, balance) AS (
    VALUES
        (101, '2026-08', 100.0),
        (101, '2026-09', 150.0),
        (102, '2026-08', 200.0),
        (102, '2026-09', 250.0)
)
SELECT SUM(balance) AS total_balance
FROM balances
WHERE month = '2026-09';

-- Answer 9.1
WITH events(event_id, tags) AS (
    VALUES
        (1, ARRAY['a', 'b']),
        (2, ARRAY[]),
        (3, CAST(NULL AS ARRAY<VARCHAR>))
)
SELECT e.event_id, t.tag
FROM events e
CROSS JOIN UNNEST(
    CASE
        WHEN e.tags IS NOT NULL AND CARDINALITY(e.tags) > 0
            THEN e.tags
        ELSE CAST(ARRAY[NULL] AS ARRAY<VARCHAR>)
    END
) AS t(tag)
ORDER BY 1, 2;

-- Answer 9.2
WITH events(event_id, items) AS (
    VALUES
        (1, CAST(ARRAY[
            ROW('new', 10.0), ROW('completed', 20.0), ROW('completed', 5.0)
        ] AS ARRAY<ROW(status VARCHAR, amount DOUBLE)>)),
        (2, CAST(ARRAY[
            ROW('new', 7.0)
        ] AS ARRAY<ROW(status VARCHAR, amount DOUBLE)>))
)
SELECT
    event_id,
    REDUCE(
        TRANSFORM(
            FILTER(items, item -> item.status = 'completed'),
            item -> item.amount
        ),
        0.0, (s, x) -> s + x, s -> s
    ) AS completed_amount
FROM events
ORDER BY 1;

-- Answer 10.1
WITH metrics(entity_id, metric_map) AS (
    VALUES
        (1, MAP(ARRAY['a', 'b', 'c'], ARRAY[10, 20, 30]))
)
SELECT m.entity_id, u.metric_key, u.metric_value
FROM metrics m
CROSS JOIN UNNEST(
    MAP_FILTER(m.metric_map, (k, v) -> k IN ('a', 'c'))
) AS u(metric_key, metric_value)
ORDER BY 2;

-- Answer 10.2
WITH events(event_id, values_array) AS (
    VALUES (1, ARRAY[30, 10, 20])
)
SELECT event_id, value, position
FROM events
CROSS JOIN UNNEST(values_array) WITH ORDINALITY AS u(value, position)
ORDER BY position;

-- Answer 11.1
SELECT
    DATE(DATE_PARSE('2026-09-15', '%Y-%m-%d')) AS parsed_date,
    DATE_DIFF('day', DATE '2026-09-01', DATE '2026-09-15') AS elapsed_days;

-- Answer 11.2
SELECT
    ELEMENT_AT(SPLIT('us-west-2', '-'), -1) AS region_suffix,
    REGEXP_EXTRACT_ALL('order 42 ships in 3 days', '\d+') AS numbers;

-- Answer 12.1
WITH numbers(num, frequency) AS (
    VALUES (5, 1), (10, 2), (15, 1)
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

-- Answer 12.2
WITH events(event_id, category) AS (
    VALUES (1, 'a'), (2, 'b'), (3, 'a'), (4, 'c'), (5, 'b'), (6, 'a')
),
distribution AS (
    SELECT HISTOGRAM(category) AS count_by_category FROM events
)
SELECT category, event_count
FROM distribution
CROSS JOIN UNNEST(count_by_category) AS u(category, event_count)
ORDER BY event_count DESC;

-- Answer 13.1
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1;

-- Answer 13.2
-- Step 1: remove the old partition.
-- Production (Hive/Iceberg):
-- DELETE FROM daily_region_totals WHERE ds = '2026-09-15';
-- Memory catalog (Codespaces) has no DELETE; runnable equivalent —
-- keep every other partition and swap it in:
CREATE TABLE daily_region_totals_kept AS
SELECT * FROM daily_region_totals WHERE ds <> '2026-09-15';
DROP TABLE daily_region_totals;
ALTER TABLE daily_region_totals_kept RENAME TO daily_region_totals;

-- Step 2: reinsert the recomputed partition.
INSERT INTO daily_region_totals
SELECT '2026-09-15' AS ds, region, CAST(SUM(amount) AS DECIMAL(12, 2)) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1, 2;

-- Answer 13.3
-- session property: "pushdown_subfields_from_lambda_enabled": "true"
SELECT
    COUNT_IF(CONTAINS(TRANSFORM(items, i -> i.status = 'returned'), TRUE)) AS orders_with_returns
FROM events
WHERE ds = '2026-11-18';

-- Answer 14.1
WITH staging(order_id) AS (VALUES (1), (2), (3), (4)),
deduped(order_id) AS (VALUES (1), (2), (3)),
enriched(order_id) AS (VALUES (1), (2), (3))
SELECT 'staging' AS stage, COUNT(*) AS row_count FROM staging
UNION ALL
SELECT 'deduped', COUNT(*) FROM deduped
UNION ALL
SELECT 'enriched', COUNT(*) FROM enriched;

-- Answer 14.2
WITH orders(order_id, amount) AS (
    VALUES (1, 10.0), (1, 10.0), (2, 20.0)
)
SELECT order_id, COUNT(1) AS row_count
FROM orders
GROUP BY 1
HAVING COUNT(1) > 1;
