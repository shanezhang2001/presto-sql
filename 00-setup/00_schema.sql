-- Presto SQL for Business Analytics — neutral sample schema
-- Run this first, then 01_seed_data.sql, then any chapter .sql.
-- Presto/Trino dialect (the book's dialect). Idempotent: safe to re-run.
-- Most chapter examples are self-contained (inline VALUES); these tables
-- back the examples that reference orders / events / customers directly.
-- DuckDB note: replace ARRAY<DOUBLE> with DOUBLE[],
-- ARRAY<ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12,2))> with
-- STRUCT(name VARCHAR, qty BIGINT, amount DECIMAL(12,2))[],
-- and MAP<VARCHAR, VARCHAR> with MAP(VARCHAR, VARCHAR).

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id    BIGINT,
    customer_id BIGINT,
    order_ts    TIMESTAMP,
    region      VARCHAR,
    channel     VARCHAR,
    status      VARCHAR,
    amount      DECIMAL(12, 2),
    update_ts   TIMESTAMP,
    ds          VARCHAR  -- partition key, 'YYYY-MM-DD' string (book convention)
);

DROP TABLE IF EXISTS events;
CREATE TABLE events (
    entity_id      BIGINT,
    event_ts       TIMESTAMP,
    event_type     VARCHAR,
    values_array   ARRAY<DOUBLE>,
    items          ARRAY<ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR)>,
    attributes_map MAP<VARCHAR, VARCHAR>,
    status         VARCHAR,
    category       VARCHAR,
    client         VARCHAR,
    orders         ARRAY<ROW(is_on_sale BOOLEAN, unit_price DOUBLE)>,
    ds             VARCHAR
);

DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id BIGINT,
    name        VARCHAR,
    region      VARCHAR,
    segment     VARCHAR,
    update_ts   TIMESTAMP,
    ds          VARCHAR  -- partition key, 'YYYY-MM-DD' string (book convention)
);
