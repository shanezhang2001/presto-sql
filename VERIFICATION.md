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

## Appendix B answer key — 2026-12-31 (PrestoDB 0.300)

Appendix B was not previously in this repo or covered above. Added
`appendix-b-answer-key/appendix_b_answer_key.sql` (all 31 answers,
generated from the book manuscript) and executed it statement-by-
statement after the three `00-setup` scripts, memory catalog:
**35/35 pass** (Answer 3.1 is two queries; Answer 13.2 is the
memory-catalog overwrite sequence). Outputs match the book, including
3.1 (3 rows / 1 row), 4.2 `present_fraction = 0.75`, 7.2 (east, west,
grand total), 14.2 `(1, 2)`.

Fixes made in book + repo from this test:
- 4.2 and the ch02/ch14 ratio queries: `1.0 * COUNT(...) / COUNT(*)`
  → `CAST(COUNT(...) AS DOUBLE) / COUNT(1)` (`1.0` is DECIMAL; decimal
  division rounded 0.75 to 0.8).
- 7.2: `ORDER BY GROUPING(region), region` (invalid) →
  `ORDER BY level DESC, region`.
- 13.2 (and §13 body / Exercise 13.2): `GROUP BY 1` → `GROUP BY 1, 2`;
  production `DELETE` kept in comments with the runnable memory-catalog
  equivalent (keep-other-partitions CTAS, drop, rename, reinsert).
  ch13 file is now 19 statements (was 17), re-verified 19/19;
  ch02 5/5 and ch14 8/8 re-verified after the ratio fix.
- 3.1: answers now carry the exercise's inline VALUES CTE, so they no
  longer run against the setup tables.
- 14.2: answer now prints the uniqueness-check query, not only its output.
