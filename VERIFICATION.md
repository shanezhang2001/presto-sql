# Verification — 2026-12-29 (DuckDB, Presto adaptations)

Method: fresh DuckDB per chapter; run `00-setup/00_schema.sql`,
`01_seed_data.sql`, `02_seed_chapter_tables.sql`, then the chapter file,
statement by statement.

- Setup: **65/65 statements pass**.
- Chapters: **117/144 executable statements pass** in DuckDB with the
  adaptations below. The other 27 are Presto/Trino-only (listed below) —
  they are the book's dialect, kept verbatim, and need Presto/Trino/Athena.
- Book fragments/templates and one intentional-failure example are kept as
  comments (marked "fragment/template from the book"), not counted above.

## DuckDB adaptations used by the verifier (repo SQL stays Presto)
- `ARRAY<T>` → `T[]`; `ARRAY<ROW(...)>` → `STRUCT(...)[]`; `MAP<K,V>` → `MAP(K,V)`
- `DATE_ADD('day', n, x)` → `x + INTERVAL (n) DAY`
- `DATE_FORMAT(x,'%Y-%m-%d')` → `strftime(x,'%Y-%m-%d')`
- `APPROX_PERCENTILE` → `approx_quantile`; `APPROX_DISTINCT` → `approx_count_distinct`
- `ELEMENT_AT(arr, i)` → `arr[i]`; `SEQUENCE(a,b)` → `range(a,b+1)`
- `WITH (partitioned_by = ...)` table property dropped

## Remaining Presto-only items (27 statements)
- Lambda array functions: TRANSFORM, FILTER, ANY_MATCH, REDUCE, MAP_FILTER,
  TRANSFORM_KEYS/VALUES, FLATTEN (ch00, ch09, ch10, ch13)
- ARRAY_SUM, ARRAYS_OVERLAP, SLICE, MAP_AGG, MAP_FROM_ENTRIES, MAP_CONCAT,
  multi-array / map UNNEST (ch07, ch09, ch10, ch12 HISTOGRAM)
- Sketches: TDIGEST_AGG/QUANTILE_AT_VALUE, APPROX_SET, HyperLogLog MERGE
  (ch12, incl. daily_customer_sketches sketch table)
- FROM_UNIXTIME/DATE_PARSE/DATE_FORMAT %i, JSON_PARSE/JSON_EXTRACT_SCALAR,
  HMAC_SHA256, DAY_OF_WEEK, SEQUENCE(date,...) (ch00, ch06, ch11)
- CHECKSUM (ch14), EXPLAIN (TYPE DISTRIBUTED) (ch13)
- Assumed production schema: events.client / events.orders struct array (ch13)

## Bugs fixed in this pass
- Seed: added orders_staging, t, customer_daily, records,
  regional_channel_counts, metric_rows, daily_region_totals,
  daily_revenue_by_day; added orders.update_ts, customers.update_ts,
  events.status, events.category.
- ch00/ch14: standalone examples now repeat their CTE (events, paired).
- ch05: INSERT INTO orders now names its columns.
- ch10: removed self-referencing daily_revenue_by_day CTE (seeded table).
- ch13: DROP TABLE IF EXISTS before recreating orders; GROUP BY 1 → 1,2 in
  daily_region_totals inserts (region was ungrouped); added two missing
  semicolons.
