-- Illustrative tables referenced by chapter examples beyond the neutral
-- schema (orders / events / customers). Run after 00_schema.sql and
-- 01_seed_data.sql. Presto/Trino dialect, idempotent.
-- Deterministic synthetic rows; columns inferred from the chapter queries.
-- Note: some chapter blocks are expression fragments (not full statements)
-- and some use Presto-only functions — run those in Presto/Trino, not DuckDB.

DROP TABLE IF EXISTS staging_orders;
CREATE TABLE staging_orders (
    order_id BIGINT, customer_id BIGINT, order_ts TIMESTAMP,
    region VARCHAR, channel VARCHAR, status VARCHAR,
    amount DECIMAL(12, 2), raw_amount VARCHAR, raw_ds VARCHAR,
    update_ts TIMESTAMP, ds DATE
);
INSERT INTO staging_orders VALUES
    (1, 101, TIMESTAMP '2026-09-15 09:00:00', 'west', 'app', 'completed', 10.00, '10.00', '2026-09-15', TIMESTAMP '2026-09-15 10:00:00', DATE '2026-09-15'),
    (1, 101, TIMESTAMP '2026-09-15 09:00:00', 'west', 'app', 'completed', 10.00, '10.00', '2026-09-15', TIMESTAMP '2026-09-15 11:00:00', DATE '2026-09-15'),
    (2, 102, TIMESTAMP '2026-09-15 12:00:00', 'east', 'web', 'completed', 20.00, 'bad',   '2026-09-15', TIMESTAMP '2026-09-15 12:30:00', DATE '2026-09-15');

DROP TABLE IF EXISTS test_output;
CREATE TABLE test_output (
    record_id BIGINT, region VARCHAR, category VARCHAR, status VARCHAR,
    metric_value DOUBLE, amount DECIMAL(12, 2), customer_id BIGINT, ds DATE
);
INSERT INTO test_output VALUES
    (1, 'west', 'a', 'completed', 10.0, 10.00, 101, DATE '2026-09-15'),
    (2, 'east', 'b', 'completed', 20.0, 20.00, 102, DATE '2026-09-15');

DROP TABLE IF EXISTS production_output;
CREATE TABLE production_output (
    record_id BIGINT, region VARCHAR, category VARCHAR, status VARCHAR,
    metric_value DOUBLE, amount DECIMAL(12, 2), customer_id BIGINT, ds DATE
);
INSERT INTO production_output VALUES
    (1, 'west', 'a', 'completed', 10.0, 10.00, 101, DATE '2026-09-15'),
    (2, 'east', 'b', 'completed', 20.0, 20.00, 102, DATE '2026-09-15');

DROP TABLE IF EXISTS orders_enriched;
CREATE TABLE orders_enriched (
    order_id BIGINT, customer_id BIGINT, region VARCHAR,
    amount DECIMAL(12, 2), ds DATE
);
INSERT INTO orders_enriched VALUES
    (1, 101, 'west', 10.00, DATE '2026-09-15'),
    (2, 102, 'east', 20.00, DATE '2026-09-15');

DROP TABLE IF EXISTS sales;
CREATE TABLE sales (amount DOUBLE);
INSERT INTO sales VALUES (10.0), (20.0), (30.0);

DROP TABLE IF EXISTS customer_totals;
CREATE TABLE customer_totals (
    customer_id BIGINT, region VARCHAR, amount DECIMAL(12, 2)
);
INSERT INTO customer_totals VALUES
    (101, 'west', 25.50), (102, 'east', 20.00), (103, 'west', 30.00);

DROP TABLE IF EXISTS dash_orders_rollup;
CREATE TABLE dash_orders_rollup (
    region VARCHAR, total_amount DECIMAL(12, 2), rollup_level VARCHAR,
    region_rolled_up BIGINT, ds DATE
);
INSERT INTO dash_orders_rollup VALUES
    ('west', 40.00, 'region only', 0, DATE '2026-09-18'),
    ('east', 20.00, 'region only', 0, DATE '2026-09-18');

DROP TABLE IF EXISTS user_activity;
CREATE TABLE user_activity (
    user_id BIGINT, first_seen_date DATE, last_seen_date DATE,
    previous_seen_date DATE, asof_date DATE
);
INSERT INTO user_activity VALUES
    (1, DATE '2026-09-10', DATE '2026-09-18', DATE '2026-09-16', DATE '2026-09-18'),
    (2, DATE '2026-09-15', DATE '2026-09-15', DATE '2026-09-14', DATE '2026-09-18');

DROP TABLE IF EXISTS measurements;
CREATE TABLE measurements (metric_value DOUBLE);
INSERT INTO measurements VALUES (10.0), (50.0), (100.0), (250.0), (500.0);

DROP TABLE IF EXISTS event_metrics;
CREATE TABLE event_metrics (
    entity_id BIGINT, metric_map MAP<BIGINT, DOUBLE>,
    required_keys ARRAY<BIGINT>
);
INSERT INTO event_metrics VALUES
    (1, MAP(ARRAY[101, 205], ARRAY[1.5, 2.5]), ARRAY[101, 205, 309]);

DROP TABLE IF EXISTS large_fact;
CREATE TABLE large_fact (join_key BIGINT, ds DATE);
INSERT INTO large_fact VALUES
    (1, DATE '2026-09-15'), (1, DATE '2026-09-15'), (2, DATE '2026-09-15');

DROP TABLE IF EXISTS orders_staging;
CREATE TABLE orders_staging (
    order_id BIGINT, customer_id BIGINT, amount DECIMAL(12, 2), ds VARCHAR
);
INSERT INTO orders_staging VALUES
    (1, 101, 10.00, '2026-09-15'), (2, 102, 20.00, '2026-09-16');

DROP TABLE IF EXISTS t;
CREATE TABLE t (a BIGINT);
INSERT INTO t VALUES (1), (NULL), (3);

DROP TABLE IF EXISTS customer_daily;
CREATE TABLE customer_daily (
    customer_id BIGINT, order_date DATE, daily_amount DECIMAL(12, 2)
);
INSERT INTO customer_daily VALUES
    (101, DATE '2026-09-15', 10.00), (101, DATE '2026-09-16', 15.50),
    (102, DATE '2026-09-15', 20.00);

DROP TABLE IF EXISTS records;
CREATE TABLE records (record_id BIGINT, applied_codes ARRAY<VARCHAR>);
INSERT INTO records VALUES (1, ARRAY['A', 'C']), (2, ARRAY['B']);

DROP TABLE IF EXISTS regional_channel_counts;
CREATE TABLE regional_channel_counts (
    region VARCHAR, channel VARCHAR, order_count BIGINT
);
INSERT INTO regional_channel_counts VALUES
    ('west', 'app', 3), ('west', 'web', 2), ('east', 'app', 1);

DROP TABLE IF EXISTS metric_rows;
CREATE TABLE metric_rows (metric_map MAP<VARCHAR, DOUBLE>);
INSERT INTO metric_rows VALUES (MAP(ARRAY['clicks', 'views'], ARRAY[10.0, 100.0]));

DROP TABLE IF EXISTS daily_region_totals;
CREATE TABLE daily_region_totals (
    ds VARCHAR, region VARCHAR, total_amount DECIMAL(12, 2)
);

DROP TABLE IF EXISTS daily_revenue_by_day;
CREATE TABLE daily_revenue_by_day (
    user_id BIGINT, ds VARCHAR, revenue DOUBLE
);
INSERT INTO daily_revenue_by_day VALUES
    (1, '2026-10-09', 10.0), (1, '2026-10-08', 5.0), (2, '2026-10-09', 7.0);
