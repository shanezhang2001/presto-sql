-- Chapter 11: Dates, strings, JSON, bitmasks, and pseudonymization
-- Presto SQL for Business Analytics — Shane Zhang
-- SQL blocks extracted verbatim from the book, in order.
-- Presto/Trino dialect. Examples are self-contained (inline VALUES)
-- unless they reference the neutral sample schema — run 00-setup first.


-- --- Date and timestamp operations ---

SELECT
    FROM_UNIXTIME(created_epoch_seconds) AS created_ts,
    DATE(DATE_PARSE(date_text, '%Y-%m-%d')) AS parsed_date,
    DATE_FORMAT(event_ts, '%Y-%m-%d %H:%i:%s') AS display_time,
    DATE_DIFF('day', start_date, end_date) AS elapsed_days,
    DATE_TRUNC('quarter', event_ts) AS quarter_start
FROM (
    VALUES (
        1757937600, '2026-09-15',
        TIMESTAMP '2026-09-15 10:30:00',
        DATE '2026-09-01', DATE '2026-09-15'
    )
) AS t(created_epoch_seconds, date_text, event_ts, start_date, end_date);


-- --- String parsing ---

SELECT
    ELEMENT_AT(SPLIT('a,b,c', ','), -1) AS last_token,
    SPLIT_PART('10.20.30.40', '.', 1) AS first_token,
    REGEXP_EXTRACT('error at https://example/path', 'https://[^\s]+')
        AS extracted_url,
    REGEXP_EXTRACT_ALL('1d 2h 14m', '\d+') AS numeric_tokens;


-- --- Parse JSON into typed structures ---

WITH sample AS (
    SELECT JSON_PARSE(
        '[{"name":"a","value":1},{"name":"b","value":2}]'
    ) AS payload
)
SELECT CAST(
    payload AS ARRAY(ROW(name VARCHAR, value BIGINT))
) AS typed_items
FROM sample;


-- --- Extract fields from raw JSON text ---

WITH events AS (
    SELECT '{"user":{"id": 101, "plan": "pro"}, "amount": 49.99}' AS raw_json
)
SELECT
    JSON_EXTRACT_SCALAR(raw_json, '$.user.id') AS user_id,    -- '101' as VARCHAR
    JSON_EXTRACT_SCALAR(raw_json, '$.user.plan') AS plan,     -- 'pro'
    JSON_EXTRACT_SCALAR(raw_json, '$.missing') AS missing     -- NULL, no error
FROM events;


-- --- Validate numeric text ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- COALESCE(
--     IS_FINITE(TRY_CAST(raw_value AS DOUBLE)),
--     FALSE
-- ) AS is_valid_number


-- --- Check an empty JSON object ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- CARDINALITY(CAST(json_value AS MAP(VARCHAR, JSON))) = 0


-- --- Test a bitmask ---

-- (fragment/template from the book — not a runnable statement; kept as comment)
-- BITWISE_AND(COALESCE(flag_mask, 0), 4) <> 0 AS third_bit_is_set


-- --- Data encryption: deterministic pseudonymization with HMAC_SHA256 ---

SELECT
    TO_BASE64(
        HMAC_SHA256(
            CAST('abc@hotmail.com' AS VARBINARY),
            CAST('encryptkey' AS VARBINARY) -- Example key only
        )
    ) AS email_encrypted;
