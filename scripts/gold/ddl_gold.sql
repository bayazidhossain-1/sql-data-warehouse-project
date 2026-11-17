/*
===============================================================================
Create Gold Layer Views
===============================================================================
Purpose:
    Creates customer and product dimensions and a sales fact view
    for reporting and analysis using cleaned Silver-layer data.

Notes:
    - Create dimension views before the sales fact view.
    - Dimension join columns must be unique to avoid duplicate sales rows.
    - ROW_NUMBER() generates keys that may change as source data changes.
    - Views read underlying data without storing separate copies.
===============================================================================
*/

USE DataWarehouse;

-- ============================================================
-- Customer Dimension
-- ============================================================
-- Combines CRM customers with ERP demographics and locations.
-- Prioritises CRM gender, using ERP when CRM is unavailable.
-- Expected grain: one row per customer.
-- ============================================================

CREATE OR REPLACE VIEW gold_dim_customers AS
SELECT
    ROW_NUMBER() OVER (
        ORDER BY ci.cst_id
    ) AS customer_key,
    ci.cst_id AS customer_id,
    ci.cst_key AS customer_number,
    ci.cst_firstname AS first_name,
    ci.cst_lastname AS last_name,
    la.cntry AS country,
    ci.cst_marital_status AS marital_status,
    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        ELSE COALESCE(ca.gen, 'n/a')
    END AS gender,
    ca.bdate AS birthdate,
    ci.cst_create_date AS create_date
FROM silver_crm_cust_info AS ci
LEFT JOIN silver_erp_cust_az12 AS ca
    ON ci.cst_key = ca.cid
LEFT JOIN silver_erp_loc_a101 AS la
    ON ci.cst_key = la.cid;


-- ============================================================
-- Product Dimension
-- ============================================================
-- Enriches current CRM products with ERP category attributes.
-- Includes only product versions with no end date.
-- Expected grain: one row per current product.
-- ============================================================

CREATE OR REPLACE VIEW gold_dim_products AS
SELECT
    ROW_NUMBER() OVER (
        ORDER BY pn.prd_start_dt, pn.prd_key
    ) AS product_key,
    pn.prd_id AS product_id,
    pn.prd_key AS product_number,
    pn.prd_nm AS product_name,
    pn.cat_id AS category_id,
    pc.cat AS category,
    pc.subcat AS subcategory,
    pc.maintenance,
    pn.prd_cost AS cost,
    pn.prd_line AS product_line,
    pn.prd_start_dt AS start_date
FROM silver_crm_prd_info AS pn
LEFT JOIN silver_erp_px_cat_g1v2 AS pc
    ON pn.cat_id = pc.id
WHERE pn.prd_end_dt IS NULL;


-- ============================================================
-- Sales Fact
-- ============================================================
-- Links Silver sales records to customer and product keys.
-- Retains all sales; unmatched dimension keys remain NULL.
-- Grain: one row per source sales record when joins are unique.
-- Products are matched to their current dimension versions.
-- ============================================================

CREATE OR REPLACE VIEW gold_fact_sales AS
SELECT
    sd.sls_ord_num AS order_number,
    pr.product_key,
    cu.customer_key,
    sd.sls_order_dt AS order_date,
    sd.sls_ship_dt AS shipping_date,
    sd.sls_due_dt AS due_date,
    sd.sls_sales AS sales_amount,
    sd.sls_quantity AS quantity,
    sd.sls_price AS price
FROM silver_crm_sales_details AS sd
LEFT JOIN gold_dim_products AS pr
    ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold_dim_customers AS cu
    ON sd.sls_cust_id = cu.customer_id;
