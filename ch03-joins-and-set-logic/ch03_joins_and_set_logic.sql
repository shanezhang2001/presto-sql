-- Chapter 3: Joins and set logic
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: state the grain before joining ---

SELECT
    COUNT(*) AS row_count,
    COUNT(DISTINCT customer_id) AS distinct_customer_count
FROM customers
WHERE ds = '2026-09-15';


-- --- Find missing matches with an anti join ---

SELECT o.*
FROM orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM customers c
    WHERE c.customer_id = o.customer_id
);


-- --- Understand ON versus WHERE in an outer join ---

-- Filters the left input to one date.
SELECT o.*, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.ds = '2026-09-15';

WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (103, 'silver')
)

SELECT o.order_id, o.customer_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
    AND o.customer_id > 101;

SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
    AND c.segment = 'gold';

SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.segment = 'gold';


-- --- Reconcile two datasets with FULL OUTER JOIN ---

WITH test_by_region AS (
    SELECT region, COUNT(*) AS test_count
    FROM test_output
    WHERE ds = '2026-09-15'
    GROUP BY 1
),
production_by_region AS (
    SELECT region, COUNT(*) AS production_count
    FROM production_output
    WHERE ds = '2026-09-15'
    GROUP BY 1
)
SELECT
    COALESCE(t.region, p.region) AS region,
    COALESCE(t.test_count, 0) AS test_count,
    COALESCE(p.production_count, 0) AS production_count,
    COALESCE(t.test_count, 0) - COALESCE(p.production_count, 0) AS difference
FROM test_by_region t
FULL OUTER JOIN production_by_region p
    ON t.region = p.region;


-- --- Self-join for a fixed-depth hierarchy ---

WITH employees(employee_id, manager_id) AS (
    VALUES
        (1, NULL),  -- head of the company
        (2, 1),
        (3, 1),
        (4, 2),
        (5, 2),
        (6, 4)
)
SELECT employee_id FROM employees WHERE manager_id = 1          -- level 1
UNION
SELECT e1.employee_id                                          -- level 2
FROM employees e1
JOIN employees e2 ON e1.manager_id = e2.employee_id
WHERE e2.manager_id = 1
UNION
SELECT e1.employee_id                                          -- level 3
FROM employees e1
JOIN employees e2 ON e1.manager_id = e2.employee_id
JOIN employees e3 ON e2.manager_id = e3.employee_id
WHERE e3.manager_id = 1
ORDER BY 1;


-- --- UNION ALL versus UNION ---
