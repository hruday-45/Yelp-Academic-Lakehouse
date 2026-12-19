# Databricks Job Orchestration

![yelp_lakehouse_job](../assets/job.png)

## Overview
The Yelp Academic Lakehouse uses Databricks Jobs to orchestrate its batch data engineering workflow.

The job, `yelp_datalakehouse_job`, coordinates catalog and schema initialization, Bronze ingestion, Silver transformations, Gold table creation, and automated data quality checks.

The workflow uses task dependencies to ensure that each processing stage executes only after its upstream requirements are satisfied.

## Execution Workflow

### 1. Environment Setup
- **Task:** `Creating_catalogs_and_schemas`

Creates the required Unity Catalog resources:
- **Catalog:** `yelp_datalakehouse`
- **Schemas:** `bronze`, `bronze_quarantine`, `silver`, `gold`
- **Volume:** `raw_files`

The notebook uses `IF NOT EXISTS` statements, making it safe to rerun.

### 2. Bronze Layer
Five notebooks ingest the raw Yelp JSON datasets into their corresponding Bronze tables.

| Task | Dataset |
| :--- | :--- |
| `bronze_business` | Business |
| `bronze_checkin` | Check-in |
| `bronze_review` | Review |
| `bronze_tip` | Tip |
| `bronze_user` | User |

All five tasks execute in parallel after environment setup completes.

### 3. Silver Layer
Each Silver transformation depends on its corresponding Bronze ingestion task.

| Task | Upstream Dependency |
| :--- | :--- |
| `silver_business` | `bronze_business` |
| `silver_checkin` | `bronze_checkin` |
| `silver_review` | `bronze_review` |
| `silver_tip` | `bronze_tip` |
| `silver_user` | `bronze_user` |

The five transformations can execute in parallel.

### 4. Silver Data Quality Checks
- **Task:** `silver_layer_quality_checks`

Executes the Silver layer SQL quality checks after all five Silver transformations succeed.

The checks validate record counts, primary keys, required fields, timestamps, and business rules.

Gold processing is configured to wait for successful completion of this task.

### 5. Gold Layer
Two analytical fact tables are created.

| Task | Dependencies |
| :--- | :--- |
| `fact_business_performance` | `silver_review`, `silver_business`, `silver_checkin`, `silver_layer_quality_checks` |
| `fact_user_engagement` | `silver_review`, `silver_user`, `silver_tip`, `silver_layer_quality_checks` |

Both Gold tasks can execute in parallel after their dependencies succeed.

### 6. Gold Data Quality Checks
- **Task:** `gold_layer_quality_checks`

Runs after both Gold fact tables are created.

Validates the Gold tables' grain, uniqueness, required fields, business rules, and aggregation consistency.

## Dependency Design
The workflow follows this execution sequence:
1. Environment setup
2. Parallel Bronze ingestion
3. Parallel Silver transformations
4. Silver quality checks
5. Parallel Gold transformations
6. Gold quality checks

Quality checks act as execution gates. A failed upstream task prevents its dependent downstream tasks from proceeding.

## Configuration
The Databricks job configuration is maintained in:

`yelp_datalakehouse_job.yml`

The configuration defines:
- Job name
- Notebook task paths
- Task dependencies
- Queue configuration
- Performance target

The job is managed and executed through the Databricks Workflows interface.

### Git Integration

The job retrieves its notebooks directly from the GitHub repository.

- **Repository:** `https://github.com/hruday-45/Yelp-Academic-Lakehouse`
- **Branch:** `main`
- **Notebook source:** `GIT`
- **Notebook paths:** Relative to the repository root.

## Execution Validation
The complete workflow was executed successfully in Databricks.

All 15 tasks completed with the **Succeeded** status, including both Silver and Gold quality-check tasks.

## Reproducibility
To execute the workflow:
1. Ensure the Yelp dataset has already been downloaded and extracted into the configured Unity Catalog Volume.
2. Ensure the required Databricks workspace resources and permissions are available.
3. Open Databricks Workflows.
4. Select `yelp_datalakehouse_job`.
5. Trigger a manual run.
6. Monitor task execution through the job DAG and run details.

The dataset download is intentionally excluded from the recurring job because the raw dataset is already available in the Unity Catalog Volume.