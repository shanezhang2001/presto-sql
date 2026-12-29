# Presto SQL for Business Analytics — companion files

## Structure
- `00-setup/00_schema.sql` + `00-setup/01_seed_data.sql` — create and populate
  the neutral sample schema used throughout the book
  (`orders`, `events`, `customers`). Presto/Trino dialect, idempotent.
  Run these first.
- `00-setup/02_seed_chapter_tables.sql` — illustrative tables some chapter
  examples reference (`staging_orders`, `test_output`, `production_output`,
  `measurements`, `event_metrics`, …), deterministic synthetic rows.
- `ch00-.../` … `ch14-.../` — one folder per chapter (Chapter 0 is the
  SELECT recap), each with `chNN_slug.sql`: the chapter's SQL blocks,
  extracted verbatim in order.

## Run
Use Presto/Trino (e.g. Trino in Docker: `docker run --name trino -d -p 8080:8080
trinodb/trino:latest`, then the query UI at http://localhost:8080), or Amazon
Athena. Run the three 00-setup scripts in order, then any chapter .sql.
Most examples are self-contained (inline VALUES). Book fragments/templates
are kept as comments. Many statements use Presto-only functions
(`TRANSFORM`, `CHECKSUM`, sketches, …), so the chapter files do not all run
unchanged in DuckDB/PostgreSQL — that is the book's dialect, kept verbatim.
See VERIFICATION.md for exact pass counts and DuckDB adaptations.
