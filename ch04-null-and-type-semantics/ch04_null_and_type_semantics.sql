-- Chapter 4: NULL and type semantics
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: three-valued logic ---

SELECT NULL = NULL AS eq_null, NULL <> 1 AS ne_one;

WITH t(a) AS (VALUES (1), (NULL), (3))
SELECT a FROM t WHERE a <> 2;


-- --- IS NULL versus = NULL ---

SELECT a FROM t WHERE a = NULL;      -- always empty; never do this
SELECT a FROM t WHERE a IS NULL;     -- the rows you meant

WITH t(old_status, new_status) AS (
    VALUES
        ('a', 'b'),
        (NULL, 'b'),
        (NULL, NULL),
        ('a', 'a')
)
SELECT
    old_status,
    new_status,
    old_status IS DISTINCT FROM new_status AS changed
FROM t;


-- --- The NOT IN null trap ---

WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (NULL), (103)
)
SELECT order_id
FROM orders
WHERE customer_id NOT IN (SELECT customer_id FROM customers);

-- NOT EXISTS: states the intent directly, null-safe.
SELECT order_id
FROM orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM customers c
    WHERE c.customer_id = o.customer_id
);

-- LEFT JOIN anti-join: equivalent only when the right side is unique on the key.
-- Duplicate right-side keys fan out before the IS NULL filter runs and corrupt
-- the result. NOT EXISTS is immune to that fan-out, which is another reason
-- it is the default choice.
SELECT o.order_id
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- --- COUNT(*) versus COUNT(column) ---

WITH t(customer_id) AS (VALUES (101), (101), (NULL))
SELECT
    COUNT(*) AS star_count,
    COUNT(customer_id) AS column_count,
    COUNT(DISTINCT customer_id) AS distinct_count
FROM t;


-- --- Implicit casts and their traps ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- WHERE customer_id = CAST('101' AS INTEGER)

SELECT
    5 / 2 AS integer_division,
    CAST(5 AS DOUBLE) / 2 AS double_division;


-- --- DECIMAL versus DOUBLE ---

SELECT
    DECIMAL '0.1' + DECIMAL '0.2' AS decimal_sum,
    CAST(0.1 AS DOUBLE) + CAST(0.2 AS DOUBLE) AS double_sum;


-- --- Integer overflow ---

SELECT TRY_CAST('99999999999999999999999' AS BIGINT) AS safe_value;


-- --- Null ordering ---

WITH t(a) AS (VALUES (2), (NULL), (1))
SELECT a FROM t ORDER BY a ASC NULLS LAST;
