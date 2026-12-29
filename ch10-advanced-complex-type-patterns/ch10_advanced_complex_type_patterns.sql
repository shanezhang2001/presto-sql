-- Chapter 10: Advanced complex-type patterns
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Filter before UNNEST ---

SELECT metric_key, metric_value
FROM event_metrics
CROSS JOIN UNNEST(
    MAP_FILTER(
        metric_map,
        (key, value) -> CONTAINS(required_keys, key)
            AND value IS NOT NULL
    )
) AS u(metric_key, metric_value);


-- --- Probe a small key allowlist without exploding a large map ---

SELECT
    requested_key,
    ELEMENT_AT(metric_map, requested_key) AS metric_value
FROM event_metrics
CROSS JOIN UNNEST(ARRAY[101, 205, 309]) AS u(requested_key)
WHERE CONTAINS(MAP_KEYS(metric_map), requested_key);


-- --- Build and aggregate sparse feature maps ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- MAP_FROM_ENTRIES(
--     TRANSFORM(
--         FILTER(MAP_KEYS(raw_feature_map), key -> CONTAINS(allowed_keys, key)),
--         key -> ROW(
--             key,
--             CAST(ELEMENT_AT(raw_feature_map, key) AS DOUBLE)
--         )
--     )
-- ) AS selected_feature_map
--
-- MAP_UNION_SUM(selected_feature_map) AS feature_total_by_key


-- --- Normalize keys and values without unnesting ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- TRANSFORM_VALUES(
--     TRANSFORM_KEYS(
--         status_by_code,
--         (code, value) -> CAST(code AS VARCHAR)
--     ),
--     (code, value) -> LOWER(TRIM(value))
-- ) AS normalized_status_by_code


-- --- Keep array position with WITH ORDINALITY ---

SELECT
    entity_id,
    value,
    position
FROM events
CROSS JOIN UNNEST(values_array)
    WITH ORDINALITY AS u(value, position);


-- --- Use a typed ROW as REDUCE state ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- REDUCE(
--     candidates,
--     CAST(
--         ROW(-1, CAST(NULL AS VARCHAR))
--         AS ROW(priority INTEGER, selected_value VARCHAR)
--     ),
--     (best, candidate) ->
--         IF(candidate.priority > best.priority, candidate, best),
--     best -> best.selected_value
-- ) AS highest_priority_value


-- --- Normalize MAP<key, ARRAY<ROW>> into ARRAY<ROW> ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- FLATTEN(
--     TRANSFORM(
--         MAP_ENTRIES(items_by_group),
--         entry -> TRANSFORM(
--             entry[2],
--             item -> CAST(
--                 ROW(entry[1], item.item_id, item.score)
--                 AS ROW(group_key VARCHAR, item_id BIGINT, score DOUBLE)
--             )
--         )
--     )
-- ) AS normalized_items


-- --- Build dense rolling-window maps with MAP_AGG, SEQUENCE, and TRANSFORM ---

-- daily_revenue_by_day: one row per (user_id, ds); ds is VARCHAR 'YYYY-MM-DD'
-- (seeded in 00-setup/02_seed_chapter_tables.sql)
WITH revenue_history AS (
    SELECT
        user_id,
        MAP_AGG(ds, revenue) AS revenue_by_day
    FROM daily_revenue_by_day
    GROUP BY user_id
)
SELECT
    h.user_id,
    MAP_FROM_ENTRIES(
        TRANSFORM(
            SEQUENCE(0, 13),
            day_offset -> ROW(
                CAST(day_offset AS INTEGER),
                COALESCE(
                    ELEMENT_AT(
                        h.revenue_by_day,
                        DATE_FORMAT(
                            -- anchor date: in production, the partition/run date
                            DATE_ADD('day', -day_offset, DATE '2026-10-09'),
                            '%Y-%m-%d'
                        )
                    ),
                    0.0
                )
            )
        )
    ) AS revenue_last_14d
FROM revenue_history AS h;

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- MAP_CONCAT(revenue_window_map, cost_window_map) AS metrics_window_14d
