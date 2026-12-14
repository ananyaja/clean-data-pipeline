# Clean Data Pipeline: Automated SQL & Python Data Quality Engineering

![Google BigQuery](https://img.shields.io/badge/Google_BigQuery-4285F4?style=for-the-badge&logo=google-cloud&logoColor=white)
![SQL](https://img.shields.io/badge/Standard_SQL-336791?style=for-the-badge&logo=postgresql&logoColor=white)
![Python](https://img.shields.io/badge/Python_3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Data Quality](https://img.shields.io/badge/Data_Quality-Audit_Ready-2EA44F?style=for-the-badge)
![Region](https://img.shields.io/badge/GCP_Region-asia--south1-FF6F00?style=for-the-badge)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)

> **Production-grade data cleaning, deduplication, and non-destructive anomaly auditing pipelines** designed for messy transactional and CRM datasets. Built to turn raw, inconsistent extracts into analytics-ready tables accompanied by executive data-quality audit reports.

---

## 💼 Hire Me on Fiverr

Need custom pipelines, deduplication workflows, or data quality audits for your team? Hire me directly on Fiverr:

* 🚀 **BigQuery SQL Pipeline:** [Order Google BigQuery SQL Pipeline & Data Quality Audit](https://www.fiverr.com/ananyaja)  
  *Custom BigQuery SQL scripts, `ROW_NUMBER()` deduplication, safe type-casting, non-destructive `dq_issues` quarantine, and executive PDF audit reports.*
* 🐍 **Python CSV & Excel Cleanup:** [Order Python CSV & Excel Data Cleaning & Audit](https://www.fiverr.com/ananyaja)  
  *Automated Python/Pandas data formatting, deduplication, schema validation, and missing-data imputation.*

---

## Table of Contents
1. [Problem Statement & Solution](#1-problem-statement--solution)
2. [Pipeline Architecture](#2-pipeline-architecture)
3. [Repository Structure](#3-repository-structure)
4. [Featured Case Study: BigQuery Orders Curation](#4-featured-case-study-bigquery-orders-curation)
5. [Quickstart & Execution (`bq` CLI)](#5-quickstart--execution-bq-cli)
6. [Key Engineering Takeaways](#6-key-engineering-takeaways)
7. [Deliverables for Data & Analytics Teams](#7-deliverables-for-data--analytics-teams)
8. [Credits & Acknowledgments](#8-credits--acknowledgments)
9. [License](#9-license)

---

## 1. Problem Statement & Solution

Raw operational exports frequently suffer from silent data corruption—duplicate order keys from retries, mixed date formats (`YYYY-MM-DD` vs. `DD/MM/YYYY`), negative or non-numeric prices (`"N/A"`), malformed email strings, and inconsistent whitespace/casing.

* **Traditional Approach:** Silently dropping invalid rows (`WHERE amount > 0`), which distorts total order volume and hides upstream system bugs.
* **This Pipeline's Approach:** Deterministic deduplication, safe type-casting (`SAFE_CAST`, `SAFE.PARSE_DATE`), and **non-destructive quarantine** via a structured `dq_issues` audit column—preserving accurate order counts while isolating invalid fields from financial aggregations.

---

## 2. Pipeline Architecture

```text
┌─────────────────────────┐      ┌──────────────────────────┐      ┌───────────────────────────┐
│   Raw Staging Layer     │      │   Transformation Layer   │      │    Curated & Audit Layer  │
│  (raw_orders / CSV)     │ ───▶ │  (BigQuery SQL / Python) │ ───▶ │      (clean_orders)       │
│                         │      │                          │      │                           │
│ • All-STRING ingestion  │      │ • ROW_NUMBER() dedup     │      │ • Typed DATE & NUMERIC    │
│ • Duplicate keys        │      │ • SAFE date/num parsing  │      │ • Nullified bad values    │
│ • Mixed formats & nulls │      │ • Regex email validation │      │ • dq_issues audit flags   │
└─────────────────────────┘      └──────────────────────────┘      └─────────────┬─────────────┘
                                                                                 │
                                                                                 ▼
                                                                   ┌───────────────────────────┐
                                                                   │ Client Audit Deliverable  │
                                                                   │ (data_quality_audit.md)   │
                                                                   │ • Before/After Scorecard  │
                                                                   │ • Root-Cause Fixes        │
                                                                   └───────────────────────────┘

```
## 3. Repository Structure

Plaintext

```
clean-data-pipeline/
├── LICENSE                                    # MIT License
├── README.md                                  # Project documentation, architecture, and takeaways
├── sql/
│   └── bigquery_orders_cleaning.sql           # End-to-end BigQuery DDL/DML cleaning & DQ flagging script
└── reports/
    └── data_quality_audit_sample.md           # Client-ready health scorecard & root-cause audit report
```

## 4. Featured Case Study: BigQuery Orders Curation

- **SQL Implementation:** [`sql/bigquery_orders_cleaning.sql`](sql/bigquery_orders_cleaning.sql)
- **Audit Report Sample:** [`reports/data_quality_audit_sample.md`](reports/data_quality_audit_sample.md)

| **Quality Dimension** | **Raw Input Issue** | **Transformation Rule** | **Audit Flag Logged** |
| --- | --- | --- | --- |
| **Uniqueness** | Duplicate `order_id` (`ORD-1001`) | `ROW_NUMBER() OVER (PARTITION BY<br>TRIM(order_id) ORDER BY ingested_at<br>DESC)` | Latest ingestion retained |
| **Completeness** | Empty string `customer_name` (`''`) | `COALESCE(NULLIF(INITCAP(TRIM(customer_name)),<br>''), 'Unknown Customer')` | `MISSING_NAME` |
| **Validity (Email)** | Malformed (`invalid-email`) or `NULL` | `REGEXP_CONTAINS(LOWER(TRIM(email)),<br>r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$')` | `INVALID_OR_NULL_EMAIL` |
| **Validity (Amount)** | Negative (`-450.00`) or text (`N/A`) | `SAFE_CAST(TRIM(amount) AS NUMERIC)` +<br>`amount >= 0` check | `INVALID_AMOUNT` |
| **Standardization** | Mixed dates (`02/11/2026` vs ISO) | `COALESCE(SAFE.PARSE_DATE('%Y-%m-%d',<br>...), SAFE.PARSE_DATE('%d/%m/%Y', ...))` | `UNPARSEABLE_DATE` |

## 5. Quickstart & Execution (`bq` CLI)

Execute the complete BigQuery dataset creation, raw seeding, and cleaning transformation directly from Google Cloud Shell:

Bash

```shell
# 1. Clone the repository
git clone [https://github.com/ananyaja/clean-data-pipeline.git](https://github.com/ananyaja/clean-data-pipeline.git)
cd clean-data-pipeline

# 2. Set your target GCP project
gcloud config set project industrial-gist-325210

# 3. Run the end-to-end SQL pipeline in asia-south1
bq --location=asia-south1 query --use_legacy_sql=false < sql/bigquery_orders_cleaning.sql
```

## 6. Key Engineering Takeaways

1. **Ingest Raw as `STRING` First:** Loading messy CSVs directly into strict `DATE` or `NUMERIC` columns risks failing entire batch jobs on a single `"N/A"` cell. Staging as `STRING` and applying `SAFE_CAST` / `SAFE.PARSE_DATE` inside SQL supports resilient ingestion.
2. **Quarantine Instead of Deleting:** Dropping bad rows silently skews operational metrics (like total order count). Nullifying only the corrupt field while populating a multi-label `dq_issues` array gives analysts clean sums and engineers exact row-level debugging clues.
3. **Deterministic Deduplication:** Tie-break duplicate primary keys using an explicit ingestion or update timestamp (`ORDER BY ingested_at DESC`) rather than arbitrary `SELECT DISTINCT` queries.
4. **Code + Governance = Client Trust:** Pairing transformation SQL with a structured Markdown health scorecard bridges the gap between raw engineering output and stakeholder decision-making.

## 7. Deliverables for Data & Analytics Teams

- **Automated BigQuery / SQL Cleaning Pipelines:** Modular, idempotent (`CREATE OR REPLACE`) transformation scripts with built-in data-quality flags.
- **Pre-Analytics Data Quality Audits:** Comprehensive before-and-after health scorecards identifying schema drift, duplicate rates, and upstream validation fixes.
- **Reproducible Python & CLI Workflows:** Scripted batch processing and Cloud Storage staging workflows ready for scheduled execution.

## 8. Credits & Acknowledgments

- **Google Gemini:** AI engineering collaborator for BigQuery SQL architecture, data-quality governance design, CLI workflow troubleshooting, and technical documentation.
- **GitHub:** Version control, open-source repository hosting, and automated contributor/license attribution.

## 9. License

This project is licensed under the **MIT License** — see the [`LICENSE`](LICENSE) file for full details. 

