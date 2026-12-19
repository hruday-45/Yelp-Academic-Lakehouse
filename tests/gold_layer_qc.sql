-- ============================================================
-- GOLD LAYER DATA QUALITY CHECKS
-- Project: Yelp Academic Dataset Lakehouse
-- Purpose: Validate Gold fact tables after transformations
-- ============================================================


-- ============================================================
-- 1. ROW COUNT VALIDATION
-- ============================================================

SELECT
    'fact_business_performance' AS table_name,
    COUNT(*) AS total_records
FROM yelp_datalakehouse.gold.fact_business_performance

UNION ALL

SELECT
    'fact_user_engagement',
    COUNT(*)
FROM yelp_datalakehouse.gold.fact_user_engagement;


-- ============================================================
-- 2. FACT GRAIN AND PRIMARY KEY VALIDATION
-- Expected grain: One row per review
-- ============================================================

-- Fact Business Performance

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT review_id) AS distinct_review_ids,
    COUNT_IF(review_id IS NULL OR TRIM(review_id) = '') AS invalid_review_ids,
    COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_difference
FROM yelp_datalakehouse.gold.fact_business_performance;


-- Fact User Engagement

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT review_id) AS distinct_review_ids,
    COUNT_IF(review_id IS NULL OR TRIM(review_id) = '') AS invalid_review_ids,
    COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_difference
FROM yelp_datalakehouse.gold.fact_user_engagement;


-- ============================================================
-- 3. REQUIRED FIELD VALIDATION
-- ============================================================

-- Fact Business Performance

SELECT
    COUNT_IF(user_id IS NULL OR TRIM(user_id) = '') AS missing_user_ids,
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS missing_business_ids,
    COUNT_IF(review_timestamp IS NULL) AS missing_review_timestamps,
    COUNT_IF(gold_processed_at IS NULL) AS missing_processing_timestamps
FROM yelp_datalakehouse.gold.fact_business_performance;


-- Fact User Engagement

SELECT
    COUNT_IF(user_id IS NULL OR TRIM(user_id) = '') AS missing_user_ids,
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS missing_business_ids,
    COUNT_IF(review_timestamp IS NULL) AS missing_review_timestamps,
    COUNT_IF(gold_processed_at IS NULL) AS missing_processing_timestamps
FROM yelp_datalakehouse.gold.fact_user_engagement;


-- ============================================================
-- 4. REFERENTIAL INTEGRITY VALIDATION
-- ============================================================

-- Fact Business Performance
-- Check whether every review has matching business information.

SELECT
    COUNT_IF(business_name IS NULL) AS unmatched_business_records
FROM yelp_datalakehouse.gold.fact_business_performance;


-- Fact User Engagement
-- Check whether every review has matching user information.

SELECT
    COUNT_IF(user_name IS NULL) AS unmatched_user_records
FROM yelp_datalakehouse.gold.fact_user_engagement;


-- ============================================================
-- 5. BUSINESS RULE VALIDATION
-- ============================================================

-- Fact Business Performance

SELECT
    COUNT_IF(review_stars < 1 OR review_stars > 5)
        AS invalid_review_ratings,

    COUNT_IF(
        business_current_avg_rating < 1
        OR business_current_avg_rating > 5
    ) AS invalid_business_ratings,

    COUNT_IF(business_total_review_count < 0)
        AS negative_business_review_counts,

    COUNT_IF(total_business_checkins < 0)
        AS negative_checkin_counts,

    COUNT_IF(
        business_latitude < -90
        OR business_latitude > 90
    ) AS invalid_latitudes,

    COUNT_IF(
        business_longitude < -180
        OR business_longitude > 180
    ) AS invalid_longitudes

FROM yelp_datalakehouse.gold.fact_business_performance;


-- Fact User Engagement

SELECT
    COUNT_IF(review_stars < 1 OR review_stars > 5)
        AS invalid_review_ratings,

    COUNT_IF(user_total_reviews < 0)
        AS negative_user_review_counts,

    COUNT_IF(user_fans < 0)
        AS negative_fan_counts,

    COUNT_IF(
        user_average_rating < 1
        OR user_average_rating > 5
    ) AS invalid_user_average_ratings,

    COUNT_IF(total_useful_votes < 0)
        AS negative_useful_votes,

    COUNT_IF(number_of_tips_written < 0)
        AS negative_tip_counts

FROM yelp_datalakehouse.gold.fact_user_engagement;


-- ============================================================
-- 6. AGGREGATION VALIDATION
-- ============================================================

-- Verify business check-in counts against Silver.

WITH expected_checkins AS (
    SELECT
        business_id,
        COUNT(checkin_timestamp) AS expected_checkins
    FROM yelp_datalakehouse.silver.checkin
    GROUP BY business_id
)

SELECT
    COUNT(*) AS mismatched_records
FROM yelp_datalakehouse.gold.fact_business_performance AS g
LEFT JOIN expected_checkins AS e
    ON g.business_id = e.business_id
WHERE g.total_business_checkins <> COALESCE(e.expected_checkins, 0);


-- Verify user-business tip counts against Silver.

WITH expected_tips AS (
    SELECT
        user_id,
        business_id,
        COUNT(tip_timestamp) AS expected_tips
    FROM yelp_datalakehouse.silver.tip
    GROUP BY user_id, business_id
)

SELECT
    COUNT(*) AS mismatched_records
FROM yelp_datalakehouse.gold.fact_user_engagement AS g
LEFT JOIN expected_tips AS e
    ON g.user_id = e.user_id
    AND g.business_id = e.business_id
WHERE g.number_of_tips_written <> COALESCE(e.expected_tips, 0);