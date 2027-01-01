# Presto SQL for Business Analytics — companion files

## Structure
- `00-setup/00_schema.sql` + `00-setup/01_seed_data.sql` — create and populate
  the neutral sample schema used throughout the book
  (`orders`, `events`, `customers`). Presto/Trino dialect, idempotent.
  Run these first. `ds` is a VARCHAR partition key (`'YYYY-MM-DD'`).
- `00-setup/02_seed_chapter_tables.sql` — illustrative tables some chapter
  examples reference (`staging_orders`, `test_output`, `production_output`,
  `measurements`, `event_metrics`, …), deterministic synthetic rows.
- `ch00-.../` … `ch14-.../` — one folder per chapter (Chapter 0 is the
  SELECT recap), each with `chNN_slug.sql`: the chapter's SQL blocks,
  in order, adjusted where needed so they run on both PrestoDB and Trino.
- `appendix-b-answer-key/appendix_b_answer_key.sql` — every Appendix B
  answer-key query, in order. Run `00-setup` first, then this file.

## Run — easiest first

### Option 1: GitHub Codespaces (free, nothing to install)
1. Sign in to GitHub, open this repository, **Code → Codespaces →
   Create codespace on main** (2-core is enough; free tier includes
   120 core-hours/month). A browser VS Code window opens.
2. In the terminal:
   ```bash
   docker run --name presto -d -p 8080:8080 prestodb/presto:latest
   docker exec -it presto presto-cli --catalog memory --schema default
   ```
3. Paste the three `00-setup` scripts in order, then any chapter `.sql`.
   Stop/delete the codespace when done to save free quota.

### Option 2: Docker on your own machine
Install Docker Desktop, then the same two commands as above. Note:
http://localhost:8080 is the Presto **status UI only — there is no query
editor there**. Enter SQL in the CLI (`docker exec -it presto presto-cli`)
or connect DBeaver (separate free install) to `localhost:8080`.

### Option 3: Amazon Athena / your company's cluster
Athena runs Presto/Trino serverless against data in S3 (pay per query).
On a Hive/Iceberg-backed cluster, the production DDL forms noted in the
chapter files (`WITH (partitioned_by = ...)`, `DELETE`) apply as written.

## Memory-catalog notes (Codespaces/Docker default)
The default `memory` catalog stores tables in RAM. It does **not**
support `partitioned_by` table properties or `DELETE`. Chapter files
keep the production form in comments and give a runnable memory form
next to it; `ds` filtering/pruning logic works the same. Tables vanish
when the container stops — re-run `00-setup` to recreate them.

Most examples are self-contained (inline VALUES). Book fragments/templates
are kept as comments. See VERIFICATION.md for pass counts on real
PrestoDB and Trino.
