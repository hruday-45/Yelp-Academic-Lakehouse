-- ============================================================
-- SILVER LAYER DATA QUALITY CHECKS
-- Project: Yelp Academic Dataset Lakehouse
-- Purpose: Validate Silver tables after transformations
-- ============================================================

-- ============================================================
-- 1. ROW COUNT VALIDATION
-- ============================================================

SELECT COUNT(*) AS total_records
FROM yelp_datalakehouse.silver.user

UNION ALL

SELECT COUNT(*)
FROM yelp_datalakehouse.silver.tip

UNION ALL

SELECT COUNT(*)
FROM yelp_datalakehouse.silver.review

UNION ALL

SELECT COUNT(*)
FROM yelp_datalakehouse.silver.checkin

UNION ALL

SELECT COUNT(*)
FROM yelp_datalakehouse.silver.business;


-- ============================================================
-- 2. PRIMARY KEY VALIDATION
-- ============================================================

-- User ID: NULL / empty / duplicate

SELECT
    COUNT_IF(user_id IS NULL OR TRIM(user_id) = '') AS invalid_ids,
    COUNT(*) - COUNT(DISTINCT user_id) AS duplicate_difference
FROM yelp_datalakehouse.silver.user;


-- Review ID: NULL / empty / duplicate

SELECT
    COUNT_IF(review_id IS NULL OR TRIM(review_id) = '') AS invalid_ids,
    COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_difference
FROM yelp_datalakehouse.silver.review;


-- Business ID: NULL / empty / duplicate

SELECT
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS invalid_ids,
    COUNT(*) - COUNT(DISTINCT business_id) AS duplicate_difference
FROM yelp_datalakehouse.silver.business;


-- ============================================================
-- 3. REQUIRED FIELD VALIDATION
-- ============================================================

-- Tip

SELECT
    COUNT_IF(user_id IS NULL OR TRIM(user_id) = '') AS missing_user_ids,
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS missing_business_ids,
    COUNT_IF(tip_timestamp IS NULL) AS missing_timestamps
FROM yelp_datalakehouse.silver.tip;


-- Review

SELECT
    COUNT_IF(user_id IS NULL OR TRIM(user_id) = '') AS missing_user_ids,
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS missing_business_ids,
    COUNT_IF(review_timestamp IS NULL) AS missing_timestamps
FROM yelp_datalakehouse.silver.review;


-- Checkin

SELECT
    COUNT_IF(business_id IS NULL OR TRIM(business_id) = '') AS missing_business_ids,
    COUNT_IF(checkin_timestamp IS NULL) AS missing_timestamps
FROM yelp_datalakehouse.silver.checkin;


-- User

SELECT
    COUNT_IF(user_since_timestamp IS NULL) AS missing_user_since_timestamps
FROM yelp_datalakehouse.silver.user;


-- Business

SELECT
    COUNT_IF(name IS NULL OR TRIM(name) = '') AS missing_business_names
FROM yelp_datalakehouse.silver.business;


-- ============================================================
-- 4. TIMESTAMP VALIDATION
-- ============================================================

SELECT
    COUNT_IF(user_since_timestamp IS NULL) AS invalid_timestamps
FROM yelp_datalakehouse.silver.user

UNION ALL

SELECT
    COUNT_IF(tip_timestamp IS NULL)
FROM yelp_datalakehouse.silver.tip

UNION ALL

SELECT
    COUNT_IF(review_timestamp IS NULL)
FROM yelp_datalakehouse.silver.review

UNION ALL

SELECT
    COUNT_IF(checkin_timestamp IS NULL)
FROM yelp_datalakehouse.silver.checkin;


-- ============================================================
-- 5. BUSINESS RULE VALIDATION
-- ============================================================

-- User

SELECT
    COUNT_IF(user_total_reviews < 0) AS negative_review_counts,
    COUNT_IF(user_fans < 0) AS negative_fan_counts,
    COUNT_IF(user_average_rating < 1 OR user_average_rating > 5)
        AS invalid_average_ratings,
    COUNT_IF(
        total_useful_votes < 0 OR
        total_funny_votes < 0 OR
        total_cool_votes < 0
    ) AS negative_vote_counts
FROM yelp_datalakehouse.silver.user;


-- Tip

SELECT
    COUNT_IF(compliment_count < 0) AS negative_compliment_counts
FROM yelp_datalakehouse.silver.tip;


-- Review
-----------------------------------------------------------
-- Expected result for negative vote counts: 5
-- Known source-data anomalies confirmed in Bronze.
-- These records are intentionally preserved in Silver.
-- Investigate only if the count changes in future runs.
-----------------------------------------------------------
SELECT
    COUNT_IF(review_stars < 1 OR review_stars > 5) AS invalid_review_ratings,
    COUNT_IF(
        useful < 0 OR funny < 0 OR cool < 0
    ) AS negative_vote_counts
FROM yelp_datalakehouse.silver.review;


-- Business

SELECT
    COUNT_IF(business_rating < 1 OR business_rating > 5)
        AS invalid_business_ratings,
    COUNT_IF(review_count < 0) AS negative_review_counts,
    COUNT_IF(latitude < -90 OR latitude > 90) AS invalid_latitudes,
    COUNT_IF(longitude < -180 OR longitude > 180) AS invalid_longitudes
FROM yelp_datalakehouse.silver.business;