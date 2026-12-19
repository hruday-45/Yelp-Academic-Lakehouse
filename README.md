# 📊 Yelp Academic Lakehouse

A distributed data engineering project built using **Databricks**, **Apache Spark**, **Unity Catalog**, and **Delta Lake**.

The project processes the Yelp Academic Dataset through a **Medallion Architecture**, transforming raw JSON data into governed, analytics-ready Gold tables.

It handles approximately:
- **6.99 million** customer reviews
- **1.98 million** user profiles
- **13.35 million** check-in timestamp events
- **150,346** businesses

The pipeline includes structured ingestion, quarantine handling, data transformation, quality validation, analytical modeling, and Databricks Jobs orchestration.

---

## 🏗️ Architecture Overview

The project follows the Medallion Architecture pattern:

![yelp_datalakehouse_architecture](./assets/architecture.png)

### 🥉 Bronze Layer — Ingestion
- Reads raw Yelp JSON files using explicitly defined PySpark schemas.
- Separates valid records from records failing key validation.
- Stores invalid records in dedicated quarantine tables.
- Preserves source data types and original structures where appropriate.

### 🥈 Silver Layer — Transformation
- Parses string fields into appropriate data types.
- Normalizes column names and adds processing metadata.
- Splits and explodes check-in timestamps into individual records.
- Converts business categories into array structures.
- Produces cleaned, analytics-ready Delta tables.

### 🥇 Gold Layer — Analytics
Two analytical fact tables are created using Spark SQL:

| Gold Table | Grain | Description |
| :--- | :--- | :--- |
| `fact_business_performance` | One row per review | Combines review and business attributes with aggregated business check-ins. |
| `fact_user_engagement` | One row per review | Combines review and user attributes with aggregated user-business tip counts. |

Both tables preserve the review-level grain through pre-aggregation and `LEFT JOIN` operations.

---

## 📈 Data Volume

| Layer | Table | Records |
| :--- | :--- | :--- |
| **Bronze** | `review` | 6,990,280 |
| **Bronze** | `user` | 1,987,897 |
| **Bronze** | `tip` | 908,915 |
| **Bronze** | `business` | 150,346 |
| **Bronze** | `checkin` | 131,930 |
| **Silver** | `review` | 6,990,280 |
| **Silver** | `user` | 1,987,897 |
| **Silver** | `tip` | 908,915 |
| **Silver** | `business` | 150,346 |
| **Silver** | `checkin` | 13,356,875 |
| **Gold** | `fact_business_performance` | 6,990,280 |
| **Gold** | `fact_user_engagement` | 6,990,280 |

---

## 🛠️ Technology Stack

| Technology | Purpose |
| :--- | :--- |
| **Databricks Free Edition** | Cloud data engineering platform |
| **Apache Spark / PySpark** | Distributed data processing |
| **Spark SQL** | Analytical transformations |
| **Delta Lake** | Transactional table storage |
| **Unity Catalog** | Data governance and organization |
| **Databricks Jobs** | Workflow orchestration |
| **Git / GitHub** | Version control and project management |

---

## 💡 Engineering Concepts Demonstrated
- Medallion Architecture
- Explicit schema enforcement
- JSON ingestion and structured processing
- Data validation and quarantine handling
- PySpark transformations
- Timestamp parsing and normalization
- Array transformations using `SPLIT` and `EXPLODE`
- SQL CTE-based pre-aggregation
- `LEFT JOIN` and analytical fact modeling
- Delta Lake table management
- Data quality checks
- Workflow dependencies and quality gates
- Git-based Databricks job configuration

---

## ✅ Data Quality and Validation

Dedicated SQL quality-check scripts are maintained under `tests/`.

The validation process covers:
- Record counts
- Primary-key uniqueness
- Required fields and null checks
- Timestamp validity
- Business-rule validation
- Fact-table grain and uniqueness
- Aggregation consistency

### ⚠️ Known Source Data Exceptions
Two source-data anomalies were identified and documented:
1. **Negative review vote counts:** Five review records contain negative vote values in the original Yelp dataset. These values were preserved rather than silently modified.
2. **Unmatched user references:** Thirty-three reviews reference user IDs that do not exist in the original user dataset. These reviews are retained, with unavailable user profile attributes represented as `NULL`.

These exceptions are documented in the data catalog and accounted for in the quality-check results.

---

## ⚙️ Workflow Orchestration

The complete pipeline is orchestrated using **Databricks Jobs**.

The workflow contains **15 tasks**:
1. Environment and catalog setup
2. Five parallel Bronze ingestion tasks
3. Five Silver transformation tasks
4. Silver quality-check gate
5. Two Gold table creation tasks
6. Gold quality-check gate

The Gold tasks execute only after the Silver quality checks succeed. Final Gold validation runs after both analytical tables are created.

The workflow was manually executed, and all 15 tasks completed successfully.

### 📄 Job Configuration
The Databricks Job configuration is maintained in:
`jobs/yelp_datalakehouse_job.yml`

The configuration uses Git-based notebook references, allowing the workflow to retrieve notebooks from the GitHub repository.

> **Prerequisite:** The Yelp Academic Dataset must already be downloaded and extracted into the configured Unity Catalog Volume before running the workflow.

---

## 📁 Repository Structure

```text
Yelp-Academic-Lakehouse/
│
├── assets/
│   ├── architecture.png
│   └── job.png
│
├── documents/
│   └── data_catalog.md
│
├── jobs/
│   ├── README.md
│   └── yelp_datalakehouse_job.yml
│
├── notebooks/
│   ├── 01_create_catalog_and_schemas.ipynb
│   ├── 02_download_yelp_dataset.ipynb
│   ├── bronze/
│   ├── silver/
│   └── gold/
│
├── tests/
│   ├── silver_layer_qc.sql
│   ├── gold_layer_qc.sql
│   └── notebooks/
│
├── .gitignore
├── LICENSE
└── README.md
```
---

## 👤 Author

**Hruday Bhaskar Madanu**
* LinkedIn: www.linkedin.com/in/hruday-bhaskar-madanu
* GitHub: https://github.com/hruday-45

---

## ⚖️ License
This project is licensed under the **MIT License**.