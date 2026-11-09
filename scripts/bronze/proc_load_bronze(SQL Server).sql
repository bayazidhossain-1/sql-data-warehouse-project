/*
===============================================================================
Stored Procedure: Load Bronze Layer
===============================================================================
Script Purpose:
    Creates or updates the 'bronze.load_bronze' stored procedure to perform
    a full refresh of six Bronze tables from CRM and ERP CSV source files.

Load Process:
    1. Truncates each target table before loading its source file.
    2. Imports comma-separated data using BULK INSERT.
    3. Skips the first row of each file, which contains column headers.
    4. Prints progress messages and the load duration for each table.
    5. Catches execution errors and prints their message, number, and state.

Target Tables:
    CRM:
        - bronze.crm_cust_info
        - bronze.crm_prd_info
        - bronze.crm_sales_details

    ERP:
        - bronze.erp_loc_a101
        - bronze.erp_cust_az12
        - bronze.erp_px_cat_g1v2

Data Handling:
    No business cleansing, deduplication, or standardisation is performed.
    Values are imported according to the target table data types.
    Business transformations are performed in the Silver layer.

Prerequisites:
    - All six target tables must already exist.
    - Source file paths must be accessible to SQL Server.
    - Required file access and database permissions must be available.

Usage:
    EXEC bronze.load_bronze;

Warning:
    Executing the procedure removes existing data from each target table
    before reloading it. The procedure has no explicit transaction covering
    all six loads, so a failure can leave the Bronze layer partially loaded.

    Errors are printed but are not rethrown to the caller.

Platform:
    Microsoft SQL Server (T-SQL).
===============================================================================

CREATE OR ALTER PROCEDURE bronze.load_bronze
AS
BEGIN
    DECLARE @start_time DATETIME,
            @end_time   DATETIME;

    BEGIN TRY
        PRINT '==================================================';
        PRINT 'Loading Bronze Layer';
        PRINT '==================================================';

        PRINT '--------------------------------------------------';
        PRINT 'Loading CRM Tables';
        PRINT '--------------------------------------------------';

        -- =====================================================
        -- CRM: Customer Information
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_cust_info';
        TRUNCATE TABLE bronze.crm_cust_info;

        PRINT '>> Inserting Data Into: bronze.crm_cust_info';

        BULK INSERT bronze.crm_cust_info
        FROM 'C:\sql\dwh_project\datasets\source_crm\cust_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

        -- =====================================================
        -- CRM: Product Information
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_prd_info';
        TRUNCATE TABLE bronze.crm_prd_info;

        PRINT '>> Inserting Data Into: bronze.crm_prd_info';

        BULK INSERT bronze.crm_prd_info
        FROM 'C:\sql\dwh_project\datasets\source_crm\prd_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

        -- =====================================================
        -- CRM: Sales Details
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.crm_sales_details';
        TRUNCATE TABLE bronze.crm_sales_details;

        PRINT '>> Inserting Data Into: bronze.crm_sales_details';

        BULK INSERT bronze.crm_sales_details
        FROM 'C:\sql\dwh_project\datasets\source_crm\sales_details.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

        PRINT '--------------------------------------------------';
        PRINT 'Loading ERP Tables';
        PRINT '--------------------------------------------------';

        -- =====================================================
        -- ERP: Customer Locations
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_loc_a101';
        TRUNCATE TABLE bronze.erp_loc_a101;

        PRINT '>> Inserting Data Into: bronze.erp_loc_a101';

        BULK INSERT bronze.erp_loc_a101
        FROM 'C:\sql\dwh_project\datasets\source_erp\loc_a101.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

        -- =====================================================
        -- ERP: Customer Demographics
        -- Reconstructed: this section is not visible.
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_cust_az12';
        TRUNCATE TABLE bronze.erp_cust_az12;

        PRINT '>> Inserting Data Into: bronze.erp_cust_az12';

        BULK INSERT bronze.erp_cust_az12
        FROM 'C:\sql\dwh_project\datasets\source_erp\cust_az12.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

        -- =====================================================
        -- ERP: Product Categories
        -- Opening lines reconstructed from the repeated pattern.
        -- =====================================================
        SET @start_time = GETDATE();

        PRINT '>> Truncating Table: bronze.erp_px_cat_g1v2';
        TRUNCATE TABLE bronze.erp_px_cat_g1v2;

        PRINT '>> Inserting Data Into: bronze.erp_px_cat_g1v2';

        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'C:\sql\dwh_project\datasets\source_erp\px_cat_g1v2.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @end_time = GETDATE();

        PRINT '>> Load Duration: '
            + CAST(
                DATEDIFF(SECOND, @start_time, @end_time)
                AS NVARCHAR
            )
            + ' seconds';

        PRINT '>> -------------';

    END TRY

    BEGIN CATCH
        PRINT '==================================================';
        PRINT 'ERROR OCCURED DURING LOADING BRONZE LAYER';
        PRINT 'Error Message' + ERROR_MESSAGE();
        PRINT 'Error Message' + CAST(ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error Message' + CAST(ERROR_STATE() AS NVARCHAR);
        PRINT '==================================================';
    END CATCH
END;
GO

-- Execute the procedure after creating it.
EXEC bronze.load_bronze;
*/
