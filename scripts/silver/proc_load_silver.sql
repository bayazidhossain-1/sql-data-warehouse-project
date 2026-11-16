-- ====================================================================
-- Stored Procedure: load_silver
-- Database: DataWarehouse
-- Description:
--   Loads and transforms data from the Bronze Layer into the
--   Silver Layer using a full-load approach.
--
-- Operations:
--   1. Truncate Silver tables.
--   2. Clean and standardize Bronze data.
--   3. Insert transformed records into Silver tables.
--   4. Display row counts and execution durations.
--   5. Report SQL errors.
--
-- Created: 2026-11-15
-- ====================================================================

USE DataWarehouse;

DROP PROCEDURE IF EXISTS load_silver;

DELIMITER $$

CREATE PROCEDURE load_silver()
BEGIN
    DECLARE v_start_time DATETIME;
    DECLARE v_end_time DATETIME;
    DECLARE v_batch_start DATETIME DEFAULT NOW();
    DECLARE v_rows_loaded BIGINT DEFAULT 0;

    -- ================================================================
    -- Error Handling
    -- ================================================================

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            @error_message = MESSAGE_TEXT,
            @error_number = MYSQL_ERRNO,
            @error_state = RETURNED_SQLSTATE;

        SELECT
            'ERROR OCCURRED DURING SILVER LAYER LOADING' AS status,
            @error_message AS error_message,
            @error_number AS error_number,
            @error_state AS sql_state;

        RESIGNAL;
    END;

    SELECT '==================================================' AS status;
    SELECT 'Loading Silver Layer' AS status;
    SELECT '==================================================' AS status;

    -- ================================================================
    -- Loading CRM Tables
    -- ================================================================

    SELECT '--------------------------------------------------' AS status;
    SELECT 'Loading CRM Tables' AS status;
    SELECT '--------------------------------------------------' AS status;

    -- ================================================================
    -- CRM: Customer Information
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_crm_cust_info' AS status;

    TRUNCATE TABLE silver_crm_cust_info;

    SELECT '>> Inserting Data Into: silver_crm_cust_info' AS status;

    INSERT INTO silver_crm_cust_info (
        cst_id,
        cst_key,
        cst_firstname,
        cst_lastname,
        cst_marital_status,
        cst_gndr,
        cst_create_date
    )
    SELECT
        cst_id,
        cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname) AS cst_lastname,

        CASE
            WHEN UPPER(TRIM(cst_marital_status)) = 'S'
                THEN 'Single'
            WHEN UPPER(TRIM(cst_marital_status)) = 'M'
                THEN 'Married'
            ELSE 'n/a'
        END AS cst_marital_status,

        CASE
            WHEN UPPER(TRIM(cst_gndr)) = 'F'
                THEN 'Female'
            WHEN UPPER(TRIM(cst_gndr)) = 'M'
                THEN 'Male'
            ELSE 'n/a'
        END AS cst_gndr,

        cst_create_date

    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY cst_id
                ORDER BY cst_create_date DESC
            ) AS flag_last
        FROM bronze_crm_cust_info
        WHERE cst_id IS NOT NULL
    ) AS t
    WHERE flag_last = 1;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> CRM Customer Information Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- CRM: Product Information
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_crm_prd_info' AS status;

    TRUNCATE TABLE silver_crm_prd_info;

    SELECT '>> Inserting Data Into: silver_crm_prd_info' AS status;

    INSERT INTO silver_crm_prd_info (
        prd_id,
        cat_id,
        prd_key,
        prd_nm,
        prd_cost,
        prd_line,
        prd_start_dt,
        prd_end_dt
    )
    SELECT
        prd_id,
        REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
        SUBSTRING(prd_key, 7) AS prd_key,
        prd_nm,
        IFNULL(prd_cost, 0) AS prd_cost,

        CASE UPPER(TRIM(prd_line))
            WHEN 'M' THEN 'Mountain'
            WHEN 'R' THEN 'Road'
            WHEN 'S' THEN 'Other Sales'
            WHEN 'T' THEN 'Touring'
            ELSE 'n/a'
        END AS prd_line,

        CAST(prd_start_dt AS DATE) AS prd_start_dt,

        CAST(
            DATE_SUB(
                LEAD(prd_start_dt) OVER (
                    PARTITION BY prd_key
                    ORDER BY prd_start_dt
                ),
                INTERVAL 1 DAY
            ) AS DATE
        ) AS prd_end_dt

    FROM bronze_crm_prd_info;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> CRM Product Information Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- CRM: Sales Details
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_crm_sales_details' AS status;

    TRUNCATE TABLE silver_crm_sales_details;

    SELECT '>> Inserting Data Into: silver_crm_sales_details' AS status;

    INSERT INTO silver_crm_sales_details (
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_sales,
        sls_quantity,
        sls_price
    )
    SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,

        CASE
            WHEN sls_order_dt = 0
              OR LENGTH(sls_order_dt) != 8
            THEN NULL
            ELSE STR_TO_DATE(sls_order_dt, '%Y%m%d')
        END AS sls_order_dt,

        CASE
            WHEN sls_ship_dt = 0
              OR LENGTH(sls_ship_dt) != 8
            THEN NULL
            ELSE STR_TO_DATE(sls_ship_dt, '%Y%m%d')
        END AS sls_ship_dt,

        CASE
            WHEN sls_due_dt = 0
              OR LENGTH(sls_due_dt) != 8
            THEN NULL
            ELSE STR_TO_DATE(sls_due_dt, '%Y%m%d')
        END AS sls_due_dt,

        CASE
            WHEN sls_sales IS NULL
              OR sls_sales <= 0
              OR sls_sales != sls_quantity * ABS(sls_price)
            THEN sls_quantity * ABS(sls_price)
            ELSE sls_sales
        END AS sls_sales,

        sls_quantity,

        CASE
            WHEN sls_price IS NULL OR sls_price = 0
            THEN ABS(sls_sales) / NULLIF(sls_quantity, 0)
            ELSE ABS(sls_price)
        END AS sls_price

    FROM bronze_crm_sales_details;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> CRM Sales Details Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- Loading ERP Tables
    -- ================================================================

    SELECT '--------------------------------------------------' AS status;
    SELECT 'Loading ERP Tables' AS status;
    SELECT '--------------------------------------------------' AS status;

    -- ================================================================
    -- ERP: Customer Demographics
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_erp_cust_az12' AS status;

    TRUNCATE TABLE silver_erp_cust_az12;

    SELECT '>> Inserting Data Into: silver_erp_cust_az12' AS status;

    INSERT INTO silver_erp_cust_az12 (
        cid,
        bdate,
        gen
    )
    SELECT
        CASE
            WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4)
            ELSE cid
        END AS cid,

        CASE
            WHEN bdate > CURDATE() THEN NULL
            ELSE bdate
        END AS bdate,

        CASE
            WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE')
                THEN 'Female'
            WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')
                THEN 'Male'
            ELSE 'n/a'
        END AS gen

    FROM bronze_erp_cust_az12;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> ERP Customer Demographics Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- ERP: Customer Locations
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_erp_loc_a101' AS status;

    TRUNCATE TABLE silver_erp_loc_a101;

    SELECT '>> Inserting Data Into: silver_erp_loc_a101' AS status;

    INSERT INTO silver_erp_loc_a101 (
        cid,
        cntry
    )
    SELECT
        REPLACE(cid, '-', '') AS cid,

        CASE
            WHEN UPPER(TRIM(cntry)) = 'DE'
                THEN 'Germany'
            WHEN UPPER(TRIM(cntry)) IN ('US', 'USA')
                THEN 'United States'
            WHEN cntry IS NULL OR TRIM(cntry) = ''
                THEN 'n/a'
            ELSE TRIM(cntry)
        END AS cntry

    FROM bronze_erp_loc_a101;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> ERP Customer Locations Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- ERP: Product Categories
    -- ================================================================

    SET v_start_time = NOW();

    SELECT '>> Truncating Table: silver_erp_px_cat_g1v2' AS status;

    TRUNCATE TABLE silver_erp_px_cat_g1v2;

    SELECT '>> Inserting Data Into: silver_erp_px_cat_g1v2' AS status;

    INSERT INTO silver_erp_px_cat_g1v2 (
        id,
        cat,
        subcat,
        maintenance
    )
    SELECT
        id,
        cat,
        subcat,
        maintenance
    FROM bronze_erp_px_cat_g1v2;

    SET v_rows_loaded = ROW_COUNT();
    SET v_end_time = NOW();

    SELECT
        '>> ERP Product Categories Loaded' AS status,
        v_rows_loaded AS rows_loaded,
        TIMESTAMPDIFF(SECOND, v_start_time, v_end_time)
            AS duration_seconds;

    SELECT '>> -------------' AS status;

    -- ================================================================
    -- Silver Layer Load Summary
    -- ================================================================

    SELECT '==================================================' AS status;
    SELECT 'Silver Layer Loading Completed Successfully' AS status;

    SELECT
        TIMESTAMPDIFF(SECOND, v_batch_start, NOW())
            AS total_duration_seconds;

    SELECT '==================================================' AS status;

END $$

DELIMITER ;
