-- Seed data for the neutral sample schema. Run after 00_schema.sql.
-- Deterministic synthetic rows (not book-exact numbers; chapter examples
-- that print exact output carry their inputs inline as VALUES).
-- Idempotent with 00_schema.sql (tables are dropped and recreated there).

INSERT INTO customers VALUES
    (101, 'Ann', 'west', 'consumer', TIMESTAMP '2026-11-20 08:00:00', '2026-11-20'),
    (102, 'Bo',  'east', 'consumer', TIMESTAMP '2026-11-20 08:00:00', '2026-11-20'),
    (103, 'Cy',  'west', 'business', TIMESTAMP '2026-11-20 08:00:00', '2026-11-20'),
    (104, 'Di',  'east', 'business', TIMESTAMP '2026-11-20 08:00:00', '2026-11-20');

INSERT INTO orders VALUES
    (1, 101, TIMESTAMP '2026-11-18 09:15:00', 'west', 'app', 'completed', 10.00, TIMESTAMP '2026-11-20 12:00:00', '2026-11-18'),
    (2, 102, TIMESTAMP '2026-11-18 11:40:00', 'east', 'web', 'completed', 20.00, TIMESTAMP '2026-11-20 12:00:00', '2026-11-18'),
    (3, 103, TIMESTAMP '2026-11-19 08:05:00', 'west', 'app', 'completed', 30.00, TIMESTAMP '2026-11-20 12:00:00', '2026-11-19'),
    (4, 101, TIMESTAMP '2026-11-19 14:22:00', 'west', 'web', 'refunded',  15.50, TIMESTAMP '2026-11-20 12:00:00', '2026-11-19'),
    (5, 104, TIMESTAMP '2026-11-20 10:31:00', 'east', 'app', 'completed', 42.75, TIMESTAMP '2026-11-20 12:00:00', '2026-11-20'),
    (6, 102, TIMESTAMP '2026-11-20 16:48:00', 'east', 'app', 'pending',   99.99, TIMESTAMP '2026-11-20 12:00:00', '2026-11-20');

INSERT INTO events VALUES
    (101, TIMESTAMP '2026-11-20 09:00:00', 'click',
     ARRAY[1.0, 2.0, 3.0],
     ARRAY[CAST(ROW('widget', 2, 9.99, 'completed') AS ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR))],
     MAP(ARRAY['source', 'device'], ARRAY['app', 'ios']),
     'active', 'click', 'acme', ARRAY[CAST(ROW(true, 120.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE)), CAST(ROW(false, 40.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE))], '2026-11-18'),
    (102, TIMESTAMP '2026-11-20 09:05:00', 'purchase',
     ARRAY[20.0],
     ARRAY[CAST(ROW('gadget', 1, 20.00, 'completed') AS ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR))],
     MAP(ARRAY['source', 'device'], ARRAY['web', 'android']),
     'completed', 'purchase', 'acme', ARRAY[CAST(ROW(false, 150.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE))], '2026-11-18'),
    (103, TIMESTAMP '2026-11-20 09:10:00', 'click',
     CAST(ARRAY[] AS ARRAY<DOUBLE>),
     CAST(ARRAY[] AS ARRAY<ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR)>),
     MAP(ARRAY['source'], ARRAY['app']),
     'active', 'click', 'globex', CAST(ARRAY[] AS ARRAY<ROW(is_on_sale BOOLEAN, unit_price DOUBLE)>), '2026-11-20');
