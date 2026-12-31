-- Chapter 9: Arrays, maps, and rows
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- The mental model ---


-- --- Array basics ---

SELECT
    CARDINALITY(ARRAY[1, 2, 2, 3]) AS element_count,
    ARRAY_DISTINCT(ARRAY[1, 2, 2, 3]) AS distinct_values,
    ELEMENT_AT(ARRAY['a', 'b', 'c'], -1) AS last_value,
    SLICE(ARRAY['a', 'b', 'c', 'd'], 2, 2) AS middle_values,
    CONTAINS(ARRAY['web', 'app'], 'app') AS contains_app;


-- --- Lambda functions: filter, transform, match, reduce ---

SELECT
    FILTER(ARRAY[5, -6, NULL, 7], x -> x > 0) AS positive_values,
    TRANSFORM(ARRAY[1, 2, 3], x -> x * x) AS squared_values,
    ANY_MATCH(ARRAY[1, 4, 7], x -> x > 5) AS has_large_value,
    REDUCE(
        ARRAY[1, 2, 3],
        0,
        (total, value) -> total + value,
        total -> total
    ) AS value_sum;


-- --- UNNEST one array ---

WITH sample(entity_id, values_array) AS (
    VALUES (1, ARRAY[10, 20, 30])
)
SELECT entity_id, value
FROM sample
CROSS JOIN UNNEST(values_array) AS u(value);


-- --- Preserve the parent row for null or empty arrays ---

-- CROSS JOIN UNNEST with an empty-array guard works on both PrestoDB
-- and Trino (LEFT JOIN UNNEST ... ON TRUE is Trino-only).
SELECT e.entity_id, u.value
FROM events e
CROSS JOIN UNNEST(
    CASE
        WHEN e.values_array IS NOT NULL AND CARDINALITY(e.values_array) > 0
            THEN e.values_array
        ELSE CAST(ARRAY[NULL] AS ARRAY<DOUBLE>)
    END
) AS u(value);


-- --- Pair multiple arrays by position ---

SELECT item_id, item_label
FROM UNNEST(
    ARRAY[1, 2, 3],
    ARRAY['a', 'b', 'c']
) AS u(item_id, item_label);


-- --- Analyze an array of rows without exploding it ---

SELECT
    entity_id,
    REDUCE(
        TRANSFORM(items, item -> CAST(COALESCE(item.amount, 0) AS DOUBLE)),
        0.0, (s, x) -> s + x, s -> s
    ) AS total_item_amount,
    ANY_MATCH(items, item -> item.status = 'completed')
        AS has_completed_item
FROM events;


-- --- Set membership: any, none, only, and all ---

WITH classified AS (
    SELECT
        record_id,
        applied_codes,
        ARRAY['A', 'B'] AS allowed_codes
    FROM records
)
SELECT
    COUNT_IF(ARRAYS_OVERLAP(applied_codes, allowed_codes)) AS any_allowed,
    COUNT_IF(
        CARDINALITY(ARRAY_EXCEPT(applied_codes, allowed_codes)) = 0
        AND CARDINALITY(applied_codes) > 0
    ) AS only_allowed,
    COUNT_IF(
        CARDINALITY(applied_codes) > 0
        AND NOT COALESCE(ARRAYS_OVERLAP(applied_codes, allowed_codes), false)
    ) AS none_allowed
FROM classified;


-- --- Cap array and map cardinality before you explode them ---

WITH big_tags AS (
    SELECT ARRAY_AGG(CAST(x AS VARCHAR)) AS tags
    FROM UNNEST(SEQUENCE(1, 5000)) AS t(x)
),
events(event_id, tags) AS (
    SELECT 1, ARRAY['a', 'b', 'c']
    UNION ALL
    SELECT 2, tags FROM big_tags
)
SELECT event_id, CARDINALITY(tags) AS n_tags
FROM events
WHERE CARDINALITY(tags) >= 1000;

WITH big_tags AS (
    SELECT ARRAY_AGG(CAST(x AS VARCHAR)) AS tags
    FROM UNNEST(SEQUENCE(1, 5000)) AS t(x)
),
events(event_id, tags) AS (
    SELECT 1, ARRAY['a', 'b', 'c']
    UNION ALL
    SELECT 2, tags FROM big_tags
)
SELECT COUNT(*) AS rows_after_cap
FROM events
CROSS JOIN UNNEST(SLICE(tags, 1, 1000)) AS t(tag)
WHERE event_id = 2;


-- --- Map basics ---

WITH sample AS (
    SELECT MAP(
        ARRAY['web', 'app'],
        ARRAY[100, 80]
    ) AS count_by_channel
)
SELECT
    ELEMENT_AT(count_by_channel, 'web') AS web_count,
    MAP_KEYS(count_by_channel) AS channels,
    MAP_VALUES(count_by_channel) AS counts
FROM sample;


-- --- Build and unnest maps ---

-- Keys must be unique within each group.
SELECT
    region,
    MAP_AGG(channel, order_count) AS order_count_by_channel
FROM regional_channel_counts
GROUP BY 1;

SELECT metric_name, metric_value
FROM metric_rows
CROSS JOIN UNNEST(metric_map) AS u(metric_name, metric_value);


-- --- Typed rows ---

WITH sample AS (
    SELECT CAST(
        ROW('web', 42)
        AS ROW(channel VARCHAR, event_count BIGINT)
    ) AS metric
)
SELECT metric.channel, metric.event_count
FROM sample;


-- --- Structs: group related columns, pay in memory ---

WITH users AS (
    SELECT CAST(
        ROW('221 B Baker St', 'London', 'NW1 6XE')
        AS ROW(street VARCHAR, city VARCHAR, zip VARCHAR)
    ) AS address
)
SELECT address.city
FROM users;

WITH orders AS (
    SELECT CAST(
        ARRAY[ROW('apple', 2, 1.50), ROW('bread', 1, 3.00)]
        AS ARRAY<ROW(item VARCHAR, qty INT, price DOUBLE)>
    ) AS items
)
SELECT item, qty, price
FROM orders
CROSS JOIN UNNEST(items) AS t(item, qty, price);

WITH p AS (
    SELECT CAST(ROW('Alice', 30) AS ROW(name VARCHAR, age INT)) AS person
)
SELECT person.name, person.age FROM p;
