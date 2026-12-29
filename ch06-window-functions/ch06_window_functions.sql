-- Chapter 6: Window functions
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Start here: ranking within a group ---

WITH ranked AS (
    SELECT
        customer_id,
        region,
        amount,
        ROW_NUMBER() OVER (
            PARTITION BY region
            ORDER BY amount DESC, customer_id
        ) AS row_position,
        DENSE_RANK() OVER (
            PARTITION BY region
            ORDER BY amount DESC
        ) AS amount_rank
    FROM customer_totals
)
SELECT *
FROM ranked
WHERE row_position <= 5;


-- --- Detect changes with LAG ---

WITH marked AS (
    SELECT
        entity_id,
        event_ts,
        status,
        CASE
            WHEN status IS DISTINCT FROM LAG(status) OVER (
                PARTITION BY entity_id
                ORDER BY event_ts
            ) THEN 1
            ELSE 0
        END AS status_changed
    FROM events
)
SELECT
    *,
    SUM(status_changed) OVER (
        PARTITION BY entity_id
        ORDER BY event_ts
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS status_period_id
FROM marked;


-- --- Moving and cumulative metrics ---

SELECT
    customer_id,
    order_date,
    daily_amount,
    AVG(daily_amount) OVER (
        PARTITION BY customer_id
        ORDER BY order_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS trailing_7_row_average,
    SUM(daily_amount) OVER (
        PARTITION BY customer_id
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_amount
FROM customer_daily;


-- --- Advanced window behavior ---


-- --- ROWS versus RANGE ---

WITH t(day, amount) AS (
    VALUES
        (1, 10.0),
        (2, 20.0),
        (2, 30.0),
        (3, 40.0)
)
SELECT
    day,
    amount,
    SUM(amount) OVER (
        ORDER BY day
        ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
    ) AS rows_sum,
    SUM(amount) OVER (
        ORDER BY day
        RANGE BETWEEN 1 PRECEDING AND CURRENT ROW
    ) AS range_sum
FROM t
ORDER BY day, amount;


-- --- FIRST_VALUE and LAST_VALUE: the frame trap ---

WITH t(day, amount) AS (
    VALUES (1, 10.0), (2, 20.0), (3, 30.0)
)
SELECT
    day,
    FIRST_VALUE(amount) OVER (ORDER BY day) AS first_amount,
    LAST_VALUE(amount) OVER (ORDER BY day) AS last_amount_default_frame,
    LAST_VALUE(amount) OVER (
        ORDER BY day
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS last_amount
FROM t
ORDER BY day;


-- --- Deterministic ordering needs a unique tiebreaker ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- ROW_NUMBER() OVER (
--     PARTITION BY region
--     ORDER BY amount DESC, order_id
-- ) AS row_position


-- --- Create a dense date series ---

WITH calendar AS (
    SELECT order_date
    FROM UNNEST(
        SEQUENCE(
            DATE '2026-09-01',
            DATE '2026-09-30',
            INTERVAL '1' DAY
        )
    ) AS u(order_date)
),
daily AS (
    SELECT DATE(order_ts) AS order_date, SUM(amount) AS daily_amount
    FROM orders
    GROUP BY 1
)
SELECT
    c.order_date,
    COALESCE(d.daily_amount, 0) AS daily_amount
FROM calendar c
LEFT JOIN daily d
    ON c.order_date = d.order_date;


-- --- Gaps and islands: contiguous ranges with the row_number trick ---

WITH periods(period_state, period_date) AS (
    VALUES
        ('succeeded', DATE '2019-01-01'),
        ('succeeded', DATE '2019-01-02'),
        ('succeeded', DATE '2019-01-04'),
        ('failed',    DATE '2019-01-06'),
        ('failed',    DATE '2019-01-07'),
        ('failed',    DATE '2019-01-09')
),
numbered AS (
    SELECT
        period_state,
        period_date,
        DATE_DIFF('day', DATE '2019-01-01', period_date)
            - ROW_NUMBER() OVER (
                PARTITION BY period_state
                ORDER BY period_date
              ) AS island_id
    FROM periods
)
SELECT
    period_state,
    MIN(period_date) AS start_date,
    MAX(period_date) AS end_date,
    COUNT(*) AS day_count
FROM numbered
GROUP BY 1, island_id
ORDER BY 2;
