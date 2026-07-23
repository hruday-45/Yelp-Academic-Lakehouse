# 🏬 YELP ACADEMIC LAKEHOUSE
A production-grade, distributed data lakehouse built on **Databricks**, **Unity Catalog**, and **Delta Lake**. This project ingests, validates, cleans, and models over **7 million core customer reviews**, **2 million user profiles**, and **13 million check-in timestamps** from the Yelp Academic Dataset into an analytical Gold layer optimized for BI reporitng.

---

## 🏗️ Architecture Overview
The pipeline follows the industry-standard **Medallion Architecture** pattern, leveraging **Unity Catalog** for centralized governance and asset registration:

                       ┌────────────────────────────────────────┐
                       │   Raw Unstructured Datasets (JSON)     │
                       └───────────────────┬────────────────────┘
                                           │
                                           ▼
     BRONZE LAYER      ┌────────────────────────────────────┐
     Ingestion &       │      bronze_<entity> Tables        │
     Data Integrity    └─────────┬────────────────┬─────────┘
                                 │                │
                          Valid Records       Invalid / Null
                                 │                │
                                 ▼                ▼
     SILVER LAYER      ┌────────────────┐   ┌─────────────┐
     Cleaning &        │ silver_<entity>│   │  bronze_    │
     Exploding         └───────┬────────┘   │ quarantine  │
                               │            └─────────────┘
                               ▼
     GOLD LAYER        ┌────────────────────────────────────┐
     Star Schema       │  gold_fact_business_performance    │
     Analytics         │  gold_fact_user_engagement         │
                       └────────────────────────────────────┘

---

## 📏 Scale & Data Volume Highlights

| Layer | Entity | Ingested / Processed Volume | Engineering Transformation |
| :--- | :--- | :--- | :--- |
| **Bronze** | `review` | 7,000,280 Rows | Strict Struct Schema Enforcement, Quarantine Routing |
| **Bronze** | `user` | 1,987,897 Rows | Structural validation & Null-bound Quarantine |
| **Silver** | `checkin` | 13,356,875 Rows | Array tokenization & `EXPLODE()` timestamp unnesting |
| **Silver** | `business` | 150,346 Rows | String splitting into array structures (`category_array`) |
| **Gold** | `business_performance` | 7,000,280 Rows | Spark SQL CTE Aggregation + `LEFT JOIN` Fact Driver |
| **Gold** | `user_engagement` | 7,000,280 Rows | User Demographics + CTE Tip aggregations |

---

## ⚙️ Tech Stack & Key Concepts
* **Engine:** Apache Spark 3.x / PySpark, Spark SQL
* **Platform:** Databricks Community Edition
* **Governance & Storage:** Databricks Unity Catalog, Delta Lake ('saveAsTable')
* **Design Patterns:** Medallion Architecture (Bronze/Silver/Gold), CTE Pre-Aggregation, Quarantine Design Pattern, Relational Star Schema Data Modeling

---

## 📁 Pipeline Layers Breakdown
### 1.Bronze Layer (Ingestion & Quarantine)
* **Goal:** Ingest raw multi-gigabyte JSON files quickly and safely while catching corrupt records.
* **Key Implementation:**
    * Bypassed `inferSchema=True` overhead by defining hardcoded `StructType` schemas to maximize read throughput.
    * Implemented conditional routing using `when/otherwise`: records passing null/key validation are appended to live Bronze tables, while corrupt payloads route to `bronze_quarantine`.

### 2. Silver Layer (Transformation & Normalization)
* **Goal:** Clean types, enforce constraints, and flatten complex structures for analytical readiness.
* **Key Implementation:**
  * Expanded comma-separated check-in strings into **13.3M individual timestamp events** using PySpark's `explode(split(...))`.
  * Parsed string business categories into true Array Types (`category_array`) for optimized down-stream filtering.
  * Applied precise timestamp casting and field renaming (`fans` --> `user_fans`).

### 3. Gold Layer (Star Schema & Business Analytics)
* **Goal:** Build high-performance analytical models optimized for Tableau and reporting.
* **Key Implementation:**
  * Built using pure **Spark SQL** with Common Table Expressions (CTEs).
  * **Fan-Out Prevention:** Aggregated high-cardinality event tables (`checkin`, `tip`) down to unique lookup keys inside CTEs *before* joining them to the core `silver_review` fact table.
  * **Data Integrity:** Applied `LEFT JOIN` boundaries starting from the review fact driver, ensuring zero transaction loss while preserving a exact 7,000,280 row match across both Gold targets.

---

## 🚀 Performance & Optimization Engineering

Despite running on a single-node Community cluster over 10GB+ of raw JSON data, execution completed in **under 1 minute per notebook layer**:

1. **Explicit Schema Enforcement:** Prevented full data passes during ingestion, saving ~50% read overhead on multi-gigabyte review files.
2. **Aggregated Joins over Direct Joins:** Pre-aggregating check-ins and tips inside CTEs prevented expensive network shuffles and memory spills during join execution.
3. **Storage Maintenance:** Applied native Delta Lake optimizations:
```
    sql
    OPTIMIZE main.yelp_lakehouse.gold_fact_business_performance;
    VACUUM main.yelp_lakehouse.gold_fact_business_performance RETAIN 7 DAYS;
```

---

## 👤 Author
* LinkedIn: www.linkedin.com/in/hruday-bhaskar-madanu
* GitHub: https://github.com/hruday-45

---

## ⚖️ License
This project is licensed under the **MIT License**.