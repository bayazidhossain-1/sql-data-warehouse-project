
-- ====================================================================
-- Silver Layer: Data Quality Checks
-- Database: DataWarehouse
-- Description:
--   Validate data quality in the Bronze and Silver layers.
--   Identify duplicates, NULL values, unwanted spaces, invalid
--   dates, inconsistent values, and unmatched reference keys.
--
-- Expected Results:
--   Validation queries should return no rows when all records
--   satisfy the specified data quality rules.
--
-- Note:
--   DISTINCT queries are used to inspect available values.
--   Some Bronze queries may return issues that are intentionally
--   corrected during Silver Layer transformations.
-- ====================================================================

USE DataWarehouse;


-- ====================================================================
-- 1. CRM: Customer Information
-- ====================================================================

-- Check 1.1: Identify duplicate or NULL customer IDs in Bronze.
-- Expected: No rows if customer IDs are unique and not NULL.

SELECT
    cst_id,
    COUNT(*) AS record_count
FROM bronze_crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;


-- Check 1.2: Identify unwanted spaces in customer first names.

SELECT
    cst_id,
    cst_firstname
FROM bronze_crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);


-- Check 1.3: Identify unwanted spaces in customer gender values.

SELECT
    cst_id,
    cst_gndr
FROM bronze_crm_cust_info
WHERE cst_gndr != TRIM(cst_gndr);


-- Check 1.4: Inspect distinct gender values before standardization.

SELECT DISTINCT
    cst_gndr
FROM bronze_crm_cust_info;


-- Check 1.5: Inspect distinct marital status values.

SELECT DISTINCT
    cst_marital_status
FROM bronze_crm_cust_info;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 1.6: Verify customer IDs are unique and not NULL.
-- Expected: No rows.

SELECT
    cst_id,
    COUNT(*) AS record_count
FROM silver_crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;


-- Check 1.7: Verify first names contain no unwanted spaces.
-- Expected: No rows.

SELECT
    cst_id,
    cst_firstname
FROM silver_crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);



-- ====================================================================
-- 2. CRM: Product Information
-- ====================================================================

-- Check 2.1: Identify duplicate or NULL product IDs in Bronze.
-- Expected: No rows if product IDs are unique and not NULL.

SELECT
    prd_id,
    COUNT(*) AS record_count
FROM bronze_crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;


-- Check 2.2: Identify unwanted spaces in product names.

SELECT
    prd_nm
FROM bronze_crm_prd_info
WHERE prd_nm != TRIM(prd_nm);


-- Check 2.3: Identify negative or NULL product costs.

SELECT
    prd_cost
FROM bronze_crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;


-- Check 2.4: Inspect distinct product-line codes.

SELECT DISTINCT
    prd_line
FROM bronze_crm_prd_info;


-- Check 2.5: Identify invalid product date ranges.
-- Product end date must not precede its start date.

SELECT *
FROM bronze_crm_prd_info
WHERE prd_end_dt < prd_start_dt;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 2.6: Verify product IDs are unique and not NULL.
-- Expected: No rows.

SELECT
    prd_id,
    COUNT(*) AS record_count
FROM silver_crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;


-- Check 2.7: Verify product costs are non-negative and not NULL.
-- Expected: No rows.

SELECT
    prd_cost
FROM silver_crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;


-- Check 2.8: Verify product end dates do not precede start dates.
-- Expected: No rows.

SELECT *
FROM silver_crm_prd_info
WHERE prd_end_dt < prd_start_dt;



-- ====================================================================
-- 3. CRM: Sales Details
-- ====================================================================

-- Check 3.1: Identify sales product keys not found in Silver CRM.
-- Expected: No rows for complete product references.
-- NOT EXISTS is used to avoid NULL-related issues with NOT IN.

SELECT
    s.sls_ord_num,
    s.sls_prd_key
FROM bronze_crm_sales_details AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_crm_prd_info AS p
    WHERE p.prd_key = s.sls_prd_key
);


-- Check 3.2: Identify sales customer IDs not found in Silver CRM.
-- Expected: No rows for complete customer references.

SELECT
    s.sls_ord_num,
    s.sls_cust_id
FROM bronze_crm_sales_details AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_crm_cust_info AS c
    WHERE c.cst_id = s.sls_cust_id
);


-- Check 3.3: Identify invalid order date formats or ranges.
-- Business rule: Dates must be between 1900 and 2050.
-- This checks numeric ranges and length, not calendar validity.

SELECT
    sls_ord_num,
    sls_order_dt
FROM bronze_crm_sales_details
WHERE sls_order_dt <= 0
   OR LENGTH(sls_order_dt) != 8
   OR sls_order_dt > 20500101
   OR sls_order_dt < 19000101;


-- Check 3.4: Identify invalid shipping date formats or ranges.

SELECT
    sls_ord_num,
    sls_ship_dt
FROM bronze_crm_sales_details
WHERE sls_ship_dt <= 0
   OR LENGTH(sls_ship_dt) != 8
   OR sls_ship_dt > 20500101
   OR sls_ship_dt < 19000101;


-- Check 3.5: Identify invalid chronological date sequences.
-- Order date should not be later than shipping or due date.

SELECT *
FROM bronze_crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;


-- Check 3.6: Identify inconsistent sales, quantity, and price.
-- Business rule: Sales = Quantity * Price.
-- All three values must be positive and not NULL.

SELECT DISTINCT
    sls_sales,
    sls_quantity,
    sls_price
FROM bronze_crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL
   OR sls_sales <= 0
   OR sls_quantity <= 0
   OR sls_price <= 0
ORDER BY
    sls_sales,
    sls_quantity,
    sls_price;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 3.7: Verify chronological order of sales dates.
-- Expected: No rows.

SELECT *
FROM silver_crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;


-- Check 3.8: Verify sales calculations and positive values.
-- Expected: No rows.

SELECT DISTINCT
    sls_sales,
    sls_quantity,
    sls_price
FROM silver_crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL
   OR sls_sales <= 0
   OR sls_quantity <= 0
   OR sls_price <= 0
ORDER BY
    sls_sales,
    sls_quantity,
    sls_price;



-- ====================================================================
-- 4. ERP: Customer Demographics
-- ====================================================================

-- Check 4.1: Inspect distinct gender values before standardization.

SELECT DISTINCT
    gen
FROM bronze_erp_cust_az12;


-- Check 4.2: Compare original and standardized gender values.
-- Used to verify the mapping rules before loading Silver.

SELECT DISTINCT
    gen AS old_gen,
    CASE
        WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE')
            THEN 'Female'
        WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')
            THEN 'Male'
        ELSE 'n/a'
    END AS standardized_gen
FROM bronze_erp_cust_az12;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 4.3: Identify future birth dates.
-- Expected: No rows.

SELECT DISTINCT
    bdate
FROM silver_erp_cust_az12
WHERE bdate > CURDATE();


-- Check 4.4: Inspect standardized gender values.
-- Expected values: Female, Male, n/a.

SELECT DISTINCT
    gen
FROM silver_erp_cust_az12;



-- ====================================================================
-- 5. ERP: Customer Locations
-- ====================================================================

-- Check 5.1: Identify ERP customer IDs missing from Silver CRM.
-- Remove hyphens before comparing customer keys.
-- Expected: No rows if every ERP location has a CRM match.

SELECT
    REPLACE(e.cid, '-', '') AS cid,
    e.cntry
FROM bronze_erp_loc_a101 AS e
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_crm_cust_info AS c
    WHERE c.cst_key = REPLACE(e.cid, '-', '')
);


-- Check 5.2: Inspect distinct country values before cleaning.

SELECT DISTINCT
    cntry
FROM bronze_erp_loc_a101
ORDER BY cntry;


-- Check 5.3: Compare original and standardized country values.
-- Verify country-code mapping and missing-value handling.

SELECT DISTINCT
    cntry AS old_cntry,
    CASE
        WHEN UPPER(TRIM(cntry)) = 'DE'
            THEN 'Germany'
        WHEN UPPER(TRIM(cntry)) IN ('US', 'USA')
            THEN 'United States'
        WHEN cntry IS NULL OR TRIM(cntry) = ''
            THEN 'n/a'
        ELSE TRIM(cntry)
    END AS standardized_cntry
FROM bronze_erp_loc_a101;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 5.4: Inspect standardized country names.
-- Expected: Consistent country names and n/a for missing values.

SELECT DISTINCT
    cntry
FROM silver_erp_loc_a101
ORDER BY cntry;



-- ====================================================================
-- 6. ERP: Product Categories
-- ====================================================================

-- Check 6.1: Identify unwanted spaces in category attributes.
-- Expected: No rows if the Bronze data requires no cleaning.

SELECT *
FROM bronze_erp_px_cat_g1v2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance);


-- Check 6.2: Inspect distinct product categories.

SELECT DISTINCT
    cat
FROM bronze_erp_px_cat_g1v2
ORDER BY cat;


-- Check 6.3: Inspect distinct product subcategories.

SELECT DISTINCT
    subcat
FROM bronze_erp_px_cat_g1v2
ORDER BY subcat;


-- ----------------------------------------------------
-- Silver Layer Validation
-- ----------------------------------------------------

-- Check 6.4: Compare Bronze and Silver row counts.
-- Expected: Equal counts because this table is copied
-- without transformation or filtering.

SELECT
    (SELECT COUNT(*)
     FROM bronze_erp_px_cat_g1v2) AS bronze_rows,

    (SELECT COUNT(*)
     FROM silver_erp_px_cat_g1v2) AS silver_rows;


-- ====================================================================
-- End of Silver Layer Data Quality Checks
-- ====================================================================
