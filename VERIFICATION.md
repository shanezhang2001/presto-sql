# Verification — 2026-12-30 (real PrestoDB + Trino)

Method: statement-by-statement via HTTP API, catalog `memory`.
Primary run: fresh schema per chapter, all three `00-setup` files, then
the chapter. Sequential run: one schema, setup then ch00→ch14 in order
(reader order). Setup counted once in totals. Book fragments/templates
and intentional-failure examples are comments, not counted.

- **PrestoDB 0.300: 209/209 pass** (setup 65/65, chapters 144/144),
  primary and sequential.
- **Trino 484: 209/209 pass** (setup 65/65, chapters 144/144),
  primary and sequential.

Per file (both engines): setup 6+3+56; ch00 33/33, ch01 4/4, ch02 5/5,
ch03 8/8, ch04 13/13, ch05 5/5, ch06 7/7, ch07 6/6, ch08 7/7,
ch09 16/16, ch10 4/4, ch11 5/5, ch12 6/6, ch13 17/17, ch14 8/8.

## Fixes from the 159/209 audit (both engines)
- Setup `ds` DATE → VARCHAR partition key, matching book DDL (22 stmts).
- `partitioned_by` / `DELETE` / `DROP COLUMN` (and PrestoDB memory
  `ADD/RENAME COLUMN`): production form kept in comments, runnable
  memory-catalog equivalent next to it (18 cascade + 3).
- Real bugs: `INSERT … WITH` order (ch05); `ARRAY_SUM` → `REDUCE`
  (Trino lacks it); `LEFT JOIN UNNEST` → `CROSS JOIN UNNEST` with
  empty-array guard (PrestoDB rejects left-join form); subquery-in-VALUES
  → precomputed CTE (ch09 ×2); bare columns → inline VALUES (ch11);
  `QUANTILE_AT_VALUE` on `QDIGEST_AGG` (both engines; TDIGEST form is
  PrestoDB-only there); `daily_customer_sketches` now created (ch12);
  seed `events.items` gained `status`, `events` gained `client`/`orders`
  for ch13; `CAST(SUM(amount) AS DECIMAL(12,2))` on typed inserts (ch13).
