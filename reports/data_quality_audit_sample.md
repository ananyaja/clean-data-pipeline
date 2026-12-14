# Data Quality & Pipeline Readiness Audit
**Prepared by:** Ananyaja Debadipta | Independent Data Analysis Researcher  
**Target Dataset:** `freelance_audit_lab.raw_orders` → `clean_orders`  
**Environment:** Google BigQuery (`asia-south1`)  

---

## 1. Executive Summary
An automated quality inspection and standardization pipeline was executed on the raw order extract (`6` ingested records). Deduplication removed **1 duplicate record (16.7%)**, and schema standardization resolved formatting inconsistencies across dates, currency strings, and status labels. **3 records** contained field-level anomalies and were flagged in `dq_issues` for upstream source remediation without blocking valid analytics.

---

## 2. Before vs. After Health Scorecard

| Metric | Raw Staging (`raw_orders`) | Production Table (`clean_orders`) | Resolution / Impact |
| :--- | :---: | :---: | :--- |
| **Total Records** | 6 | 5 | 1 duplicate `order_id` removed (latest timestamp retained) |
| **Valid Date Parsing** | 83.3% (5/6 ISO) | 100.0% (5/5 `DATE`) | Normalized mixed `DD/MM/YYYY` and `YYYY-MM-DD` strings |
| **Valid Numeric Amounts** | 66.7% (4/6) | 60.0% (3/5 valid) | Cast `STRING` to `NUMERIC`; nullified negative (`-450.00`) and `N/A` values |
| **Valid Contact Emails** | 66.7% (4/6) | 60.0% (3/5 valid) | Standardized lowercase; quarantined malformed (`invalid-email`) and `NULL` entries |
| **Casing & Whitespace** | Inconsistent | 100% Standardized | Applied `TRIM`, `INITCAP` on names, and `UPPER` on order statuses |

---

## 3. Issue Breakdown & Root-Cause Diagnostics

| Anomaly Code | Affected Rows | Example Input | Cleaning Rule Applied | Recommended Upstream Fix |
| :--- | :---: | :--- | :--- | :--- |
| `DUPLICATE_KEY` | 1 | `ORD-1001` (2 entries) | Deduplicated via `ROW_NUMBER()` keeping latest `ingested_at` | Enforce primary-key upsert logic at ingestion layer |
| `INVALID_AMOUNT` | 2 | `-450.00`, `N/A` | Converted non-numeric/negative values to `NULL` | Add `CHECK (amount >= 0)` validation in checkout API |
| `INVALID_OR_NULL_EMAIL` | 2 | `invalid-email`, `NULL` | Regex-validated RFC pattern; nullified invalid strings | Require frontend email regex validation before submission |
| `MISSING_NAME` | 1 | `''` (empty string) | Imputed `'Unknown Customer'` and logged `MISSING_NAME` flag | Disallow blank strings in customer profile form |

---

## 4. Pipeline Artifacts & Reproducibility
* **SQL Pipeline:** `sql/bigquery_orders_cleaning.sql`
* **Deduplication Logic:** Deterministic window function (`PARTITION BY order_id ORDER BY ingested_at DESC`).
* **Non-Destructive Quarantine:** Problematic fields are nullified and tagged in `dq_issues` rather than silently deleting rows, preserving accurate order counts while preventing skewed revenue sums.
