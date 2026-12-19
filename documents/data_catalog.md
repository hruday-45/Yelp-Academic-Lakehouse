# Gold Layer Data Catalog

## Purpose
The Gold layer contains business-ready analytical fact tables built from the Silver layer. It combines review activity with relevant business and user attributes, providing a structured foundation for reporting and analytical workloads.

The layer contains two fact tables, both maintained at review-level grain.

## Gold Tables

| Table | Grain | Analytical Focus |
| :--- | :--- | :--- |
| `fact_business_performance` | One row per review | Business performance, customer ratings, business attributes, and check-in activity. |
| `fact_user_engagement` | One row per review | User engagement, review activity, user attributes, and tip-writing activity. |

## Data Flow

### `fact_business_performance`
- **Silver Review** — driving dataset.
- **Silver Business** — business attributes.
- **Silver Checkin** — aggregated business check-in activity.

### `fact_user_engagement`
- **Silver Review** — driving dataset.
- **Silver User** — user profile attributes.
- **Silver Tip** — aggregated user-business tip activity.

## Design Principles
- **Review-level grain:** Both fact tables preserve one record per review.
- **Left joins:** Review records are retained even when corresponding business or user dimension records are unavailable.
- **Pre-aggregation:** Check-ins and tips are aggregated before joining to prevent unintended row multiplication.
- **Idempotent processing:** `CREATE OR REPLACE TABLE` supports repeatable full-refresh execution.
- **Processing metadata:** Each table includes `gold_processed_at` to record its processing timestamp.
- **Data quality:** Gold QC checks record uniqueness, required fields, business rules, referential integrity, and aggregation consistency, with known exceptions documented separately.

## Analytical Use Cases

### Business Performance
- Compare business ratings and review activity.
- Analyze business popularity through check-in activity.
- Explore business performance by location, category, and operating status.

### User Engagement
- Analyze user review contributions and ratings.
- Examine user engagement through useful votes and fan counts.
- Compare tip-writing activity across users and businesses.
- Identify relationships between review activity and user engagement.

## Known Data Quality Exception
The `fact_user_engagement` table contains 33 reviews whose user identifiers do not have corresponding records in the source User dataset. These records are intentionally preserved, with user identifiers retained and unavailable user profile attributes left `NULL`.

---

## 1. fact_business_performance

### Table Overview

| Property | Description |
| :--- | :--- |
| **Table Name** | `fact_business_performance` |
| **Full Table Name** | `yelp_datalakehouse.gold.fact_business_performance` |
| **Layer** | Gold |
| **Table Type** | Fact table |
| **Storage Format** | Delta |
| **Grain** | One row per review |
| **Primary Key** | `review_id` |
| **Source Tables** | `silver.review`, `silver.business`, `silver.checkin` |

### Business Purpose
Provides a consolidated view of business performance by combining individual customer reviews with business attributes and aggregated check-in activity.

The table supports analysis of:
- Customer review ratings and feedback.
- Business locations and operating status.
- Business popularity through check-in activity.
- Relationships between review activity and business performance.

### Column-Level Data Dictionary

| Column | Data Type | Description |
| :--- | :--- | :--- |
| `review_id` | `STRING` | Unique identifier of the review. |
| `user_id` | `STRING` | Identifier of the user who submitted the review. |
| `review_stars` | `DOUBLE` | Star rating assigned by the reviewer. |
| `review_useful_votes` | `INT` | Number of useful votes received by the review. |
| `review_funny_votes` | `INT` | Number of funny votes received by the review. |
| `review_cool_votes` | `INT` | Number of cool votes received by the review. |
| `review_timestamp` | `TIMESTAMP` | Timestamp when the review was submitted. |
| `business_id` | `STRING` | Identifier of the business being reviewed. |
| `business_name` | `STRING` | Name of the business. |
| `business_city` | `STRING` | City where the business is located. |
| `business_state` | `STRING` | State where the business is located. |
| `business_postal_code` | `STRING` | Postal code of the business location. |
| `business_latitude` | `DOUBLE` | Geographic latitude of the business. |
| `business_longitude` | `DOUBLE` | Geographic longitude of the business. |
| `business_current_avg_rating` | `DOUBLE` | Average rating recorded for the business in the source dataset. |
| `business_total_review_count` | `INT` | Total number of reviews recorded for the business. |
| `business_is_open` | `BOOLEAN` | Indicates whether the business is marked as open in the source dataset. |
| `business_categories` | `ARRAY<STRING>` | Categories associated with the business. |
| `total_business_checkins` | `BIGINT` | Total number of check-in records associated with the business. |
| `gold_processed_at` | `TIMESTAMP` | Timestamp when the Gold table was processed. |

### Transformation Logic
1. Silver Review acts as the driving dataset.
2. Silver Business is `LEFT JOIN`ed using `business_id` to enrich reviews with business attributes.
3. Silver Checkin is aggregated by `business_id`, counting check-in timestamps.
4. The aggregated check-in data is `LEFT JOIN`ed to the review records using `business_id`.
5. Missing check-in counts are replaced with zero using `COALESCE`.
6. `gold_processed_at` records the processing timestamp.
7. The resulting table is created using `CREATE OR REPLACE TABLE`.

### Important Data Considerations
- **Fact grain:** Each record represents one review. Multiple reviews for the same business produce multiple rows.
- **Business metrics:** `total_business_checkins` is a business-level aggregate repeated across that business's review records. Do not sum this column directly across all fact rows when calculating total business check-ins.
- **Business attributes:** Rating, review count, location, and operating status represent attributes from the available source dataset, not necessarily historical values at the time of each review.
- **Postal codes:** Stored as `STRING` to preserve formatting, including potential leading zeros.
- **Missing dimension records:** The `LEFT JOIN` preserves review records even when a corresponding business record is unavailable.

### Data Quality
The Gold QC checks cover:
- Review identifier completeness and uniqueness.
- Required field validation.
- Business referential integrity.
- Rating and numerical business-rule validation.
- Geographic coordinate validation.
- Check-in aggregation consistency against Silver.

**Known exceptions:** None reported for this table's completed QC.

---

## 2. fact_user_engagement

### Table Overview

| Property | Description |
| :--- | :--- |
| **Table Name** | `fact_user_engagement` |
| **Full Table Name** | `yelp_datalakehouse.gold.fact_user_engagement` |
| **Layer** | Gold |
| **Table Type** | Fact table |
| **Storage Format** | Delta |
| **Grain** | One row per review |
| **Primary Key** | `review_id` |
| **Source Tables** | `silver.review`, `silver.user`, `silver.tip` |

### Business Purpose
Provides a consolidated view of user engagement by combining individual customer reviews with user profile attributes and aggregated tip activity.

The table supports analysis of:
- User review activity and contribution history.
- Review ratings and written feedback.
- User popularity through fan counts.
- User engagement through useful votes.
- Tip-writing activity for specific user-business combinations.

### Column-Level Data Dictionary

| Column | Data Type | Description |
| :--- | :--- | :--- |
| `review_id` | `STRING` | Unique identifier of the review. |
| `review_stars` | `DOUBLE` | Star rating assigned by the reviewer. |
| `review_timestamp` | `TIMESTAMP` | Timestamp when the review was submitted. |
| `review_text` | `STRING` | Textual content of the review. |
| `user_id` | `STRING` | Identifier of the user who submitted the review. |
| `user_name` | `STRING` | Name of the reviewing user. |
| `user_total_reviews` | `INT` | Total number of reviews submitted by the user. |
| `user_since_timestamp` | `TIMESTAMP` | Timestamp indicating when the user joined Yelp. |
| `user_fans` | `INT` | Number of fans associated with the user. |
| `user_average_rating` | `DOUBLE` | Average rating associated with the user's reviews. |
| `total_useful_votes` | `INT` | Aggregate useful-vote count associated with the user, as recorded in the Yelp User dataset. |
| `business_id` | `STRING` | Identifier of the business being reviewed. |
| `number_of_tips_written` | `BIGINT` | Number of tips written by the user for the specific business associated with the review. |
| `gold_processed_at` | `TIMESTAMP` | Timestamp when the Gold table was processed. |

### Transformation Logic
1. Silver Review acts as the driving dataset.
2. Silver User is `LEFT JOIN`ed using `user_id` to enrich review records with user attributes.
3. Silver Tip is aggregated by `user_id` and `business_id`, counting tip timestamps.
4. The aggregated tip data is `LEFT JOIN`ed to reviews using both `user_id` and `business_id`.
5. Missing tip counts are replaced with zero using `COALESCE`.
6. The review's `user_id` is retained directly from Silver Review to preserve the identifier when a matching user dimension record is unavailable.
7. `gold_processed_at` records the processing timestamp.
8. The resulting table is created using `CREATE OR REPLACE TABLE`.

### Important Data Considerations
- **Fact grain:** Each record represents one review. A user or business can therefore appear in multiple records.
- **Tip aggregation:** `number_of_tips_written` represents tips written by a particular user for the particular business associated with that review. It is not the user's overall tip count.
- **User attributes:** User profile metrics represent values available in the source dataset and are not necessarily historical snapshots at the time of the review.
- **Missing user dimension records:** The `LEFT JOIN` preserves reviews even when a corresponding user record is unavailable. In such cases, user profile attributes can be `NULL` while `user_id` remains populated.

### Data Quality
The Gold QC checks cover:
- Review identifier completeness and uniqueness.
- Required field validation.
- User identifier preservation.
- User referential integrity.
- Review rating and numerical business-rule validation.
- Tip aggregation consistency against Silver.

**Known exception:** 33 review records reference users absent from both Bronze User and Silver User. These records are preserved intentionally. Their `user_id` values are retained, while user profile attributes are `NULL`.