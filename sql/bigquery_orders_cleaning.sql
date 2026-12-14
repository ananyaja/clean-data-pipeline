-- 1. Create dataset
CREATE SCHEMA IF NOT EXISTS `industrial-gist-325210.freelance_audit_lab`
OPTIONS (location = 'asia-south1');

-- 2. Create and populate raw staging table
CREATE OR REPLACE TABLE `industrial-gist-325210.freelance_audit_lab.raw_orders` AS
SELECT * FROM UNNEST([
  STRUCT('ORD-1001' AS order_id, '  rahul sharma ' AS customer_name, 'RAHUL@EXAMPLE.COM' AS email, '2026-11-01' AS order_date, '1250.50' AS amount, 'completed' AS status, TIMESTAMP '2026-11-01 10:00:00 UTC' AS ingested_at),
  STRUCT('ORD-1001', 'Rahul Sharma', 'rahul@example.com', '2026-11-01', '1250.50', 'COMPLETED', TIMESTAMP '2026-11-01 10:05:00 UTC'),
  STRUCT('ORD-1002', 'Priya Nair', 'priya.nair@domain.com', '02/11/2026', '890.00', 'Pending', TIMESTAMP '2026-11-02 11:20:00 UTC'),
  STRUCT('ORD-1003', '', 'amit.verma@test.org', '2026-11-03', '-450.00', 'completed', TIMESTAMP '2026-11-03 09:15:00 UTC'),
  STRUCT('ORD-1004', 'Sneha Das', 'invalid-email', '2026-11-04', 'N/A', 'cancelled', TIMESTAMP '2026-11-04 14:30:00 UTC'),
  STRUCT('ORD-1005', 'Vikram Rao', NULL, '2026-11-05', '2100.00', '  shipped ', TIMESTAMP '2026-11-05 16:45:00 UTC')
]);

-- 3. Deduplicate, standardize, and flag data quality anomalies
CREATE OR REPLACE TABLE `industrial-gist-325210.freelance_audit_lab.clean_orders` AS
WITH deduplicated AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY TRIM(order_id)
      ORDER BY ingested_at DESC
    ) AS row_num
  FROM `industrial-gist-325210.freelance_audit_lab.raw_orders`
),
standardized AS (
  SELECT
    TRIM(order_id) AS order_id,
    NULLIF(INITCAP(TRIM(customer_name)), '') AS customer_name,
    NULLIF(LOWER(TRIM(email)), '') AS email,
    COALESCE(
      SAFE.PARSE_DATE('%Y-%m-%d', TRIM(order_date)),
      SAFE.PARSE_DATE('%d/%m/%Y', TRIM(order_date))
    ) AS order_date,
    SAFE_CAST(TRIM(amount) AS NUMERIC) AS amount,
    UPPER(TRIM(status)) AS status,
    ingested_at
  FROM deduplicated
  WHERE row_num = 1
)
SELECT
  order_id,
  COALESCE(customer_name, 'Unknown Customer') AS customer_name,
  CASE
    WHEN REGEXP_CONTAINS(email, r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$') THEN email
    ELSE NULL
  END AS valid_email,
  order_date,
  CASE
    WHEN amount >= 0 THEN amount
    ELSE NULL
  END AS clean_amount,
  status,
  ARRAY_TO_STRING(
    ARRAY(
      SELECT issue FROM UNNEST([
        IF(customer_name IS NULL, 'MISSING_NAME', NULL),
        IF(email IS NULL OR NOT REGEXP_CONTAINS(email, r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$'), 'INVALID_OR_NULL_EMAIL', NULL),
        IF(order_date IS NULL, 'UNPARSEABLE_DATE', NULL),
        IF(amount IS NULL OR amount < 0, 'INVALID_AMOUNT', NULL)
      ]) AS issue
      WHERE issue IS NOT NULL
    ),
    '; '
  ) AS dq_issues
FROM standardized;
