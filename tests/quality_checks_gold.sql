/*
===============================================================================
Gold Layer Quality Checks
===============================================================================
Purpose:
    Validate dimension uniqueness, data completeness, sales reconciliation,
    and relationships between Gold views.

Usage:
    Run after creating the Gold views and completing the Silver load.

Expected Results:
    - Exception queries: no rows.
    - Reconciliation queries: matching counts and totals.

Notes:
    These checks only read data; they do not modify it.
    Investigate returned records before treating them as errors.
===============================================================================
*/

USE DataWarehouse;

-- ============================================================
-- 1. Customer Dimension: Unique Customer Identifiers
-- ============================================================
-- Why:
--   Each customer should appear once after integrating CRM
--   and ERP data. Duplicate identifiers can multiply sales rows.
-- Expected result: no rows.

SELECT
    customer_id,
    COUNT(*) AS occurrence_count
FROM gold_dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT
    customer_number,
    COUNT(*) AS occurrence_count
FROM gold_dim_customers
GROUP BY customer_number
HAVING COUNT(*) > 1;


-- ============================================================
-- 2. Customer Dimension: Key and Identifier Completeness
-- ============================================================
-- Why:
--   Customer keys and source identifiers are required to
--   identify customers and link them to sales.
-- Expected result: no rows.

SELECT *
FROM gold_dim_customers
WHERE customer_key IS NULL
   OR customer_id IS NULL
   OR customer_number IS NULL
   OR TRIM(customer_number) = '';

SELECT
    customer_key,
    COUNT(*) AS occurrence_count
FROM gold_dim_customers
GROUP BY customer_key
HAVING COUNT(*) > 1;


-- ============================================================
-- 3. Customer Dimension: Gender Standardisation
-- ============================================================
-- Why:
--   Integrated gender values should follow the agreed
--   reporting categories after CRM/ERP source prioritisation.
-- Expected result: no rows.

SELECT *
FROM gold_dim_customers
WHERE gender IS NULL
   OR gender NOT IN ('Male', 'Female', 'n/a');


-- ============================================================
-- 4. Customer Dimension: Row Count Reconciliation
-- ============================================================
-- Why:
--   LEFT JOINs should retain every Silver CRM customer
--   without adding rows through multiple ERP matches.
-- Expected result: source_rows = dimension_rows.

SELECT
    (SELECT COUNT(*)
     FROM silver_crm_cust_info) AS source_rows,

    (SELECT COUNT(*)
     FROM gold_dim_customers) AS dimension_rows;


-- ============================================================
-- 5. Product Dimension: Unique Current Products
-- ============================================================
-- Why:
--   Each product number should have one current dimension
--   record. Multiple matches can duplicate sales records.
-- Expected result: no rows.

SELECT
    product_number,
    COUNT(*) AS occurrence_count
FROM gold_dim_products
GROUP BY product_number
HAVING COUNT(*) > 1;


-- ============================================================
-- 6. Product Dimension: Key and Identifier Completeness
-- ============================================================
-- Why:
--   Product keys and identifiers are needed to identify
--   products and connect them to sales.
-- Expected result: no rows.

SELECT *
FROM gold_dim_products
WHERE product_key IS NULL
   OR product_id IS NULL
   OR product_number IS NULL
   OR TRIM(product_number) = '';

SELECT
    product_key,
    COUNT(*) AS occurrence_count
FROM gold_dim_products
GROUP BY product_key
HAVING COUNT(*) > 1;


-- ============================================================
-- 7. Product Dimension: Category Match Completeness
-- ============================================================
-- Why:
--   Identify current products without matching ERP category
--   records. Missing matches leave category attributes unavailable.
-- Expected result: no rows if every product requires a category.

SELECT
    pn.prd_id,
    pn.prd_key,
    pn.cat_id
FROM silver_crm_prd_info AS pn
LEFT JOIN silver_erp_px_cat_g1v2 AS pc
    ON pn.cat_id = pc.id
WHERE pn.prd_end_dt IS NULL
  AND pc.id IS NULL;


-- ============================================================
-- 8. Product Dimension: Current Product Reconciliation
-- ============================================================
-- Why:
--   The dimension should contain all current Silver product
--   records without additional rows from category joins.
-- Expected result: source_rows = dimension_rows.

SELECT
    (SELECT COUNT(*)
     FROM silver_crm_prd_info
     WHERE prd_end_dt IS NULL) AS source_rows,

    (SELECT COUNT(*)
     FROM gold_dim_products) AS dimension_rows;


-- ============================================================
-- 9. Sales Fact: Missing Dimension Keys
-- ============================================================
-- Why:
--   NULL keys indicate sales that could not be matched
--   to a customer or current product.
-- Expected result: no rows.

SELECT *
FROM gold_fact_sales
WHERE product_key IS NULL
   OR customer_key IS NULL;


-- ============================================================
-- 10. Sales Fact: Customer Relationship Integrity
-- ============================================================
-- Why:
--   Verify that each sales customer key resolves to a
--   customer dimension record, including checking NULL keys.
-- Expected result: no rows.

SELECT f.*
FROM gold_fact_sales AS f
LEFT JOIN gold_dim_customers AS c
    ON f.customer_key = c.customer_key
WHERE c.customer_key IS NULL;


-- ============================================================
-- 11. Sales Fact: Product Relationship Integrity
-- ============================================================
-- Why:
--   Verify that each sales product key resolves to a
--   product dimension record, including checking NULL keys.
-- Expected result: no rows.

SELECT f.*
FROM gold_fact_sales AS f
LEFT JOIN gold_dim_products AS p
    ON f.product_key = p.product_key
WHERE p.product_key IS NULL;


-- ============================================================
-- 12. Sales Fact: Row Count Reconciliation
-- ============================================================
-- Why:
--   Dimension joins must preserve the number of Silver sales
--   records. A higher count indicates multiple dimension matches.
-- Expected result: source_rows = fact_rows.

SELECT
    (SELECT COUNT(*)
     FROM silver_crm_sales_details) AS source_rows,

    (SELECT COUNT(*)
     FROM gold_fact_sales) AS fact_rows;


-- ============================================================
-- 13. Sales Fact: Measure Reconciliation
-- ============================================================
-- Why:
--   Integrating dimension keys must not change total sales
--   amounts or quantities.
-- Expected result:
--   source_sales = fact_sales and source_quantity = fact_quantity.
--   SUM returns NULL when no non-NULL values are available.

SELECT
    (SELECT SUM(sls_sales)
     FROM silver_crm_sales_details) AS source_sales,

    (SELECT SUM(sales_amount)
     FROM gold_fact_sales) AS fact_sales,

    (SELECT SUM(sls_quantity)
     FROM silver_crm_sales_details) AS source_quantity,

    (SELECT SUM(quantity)
     FROM gold_fact_sales) AS fact_quantity;


-- ============================================================
-- 14. Sales Fact: Required Values and Measure Consistency
-- ============================================================
-- Why:
--   Confirm the cleaned sales follow this project's rules:
--   a populated order number, positive quantity, non-negative
--   amounts, and sales amount equal to quantity multiplied by price.
-- Expected result: no rows.
-- Note:
--   These rules assume sales only; returns need separate rules.

SELECT *
FROM gold_fact_sales
WHERE order_number IS NULL
   OR TRIM(order_number) = ''
   OR quantity IS NULL
   OR quantity <= 0
   OR sales_amount IS NULL
   OR sales_amount < 0
   OR price IS NULL
   OR price < 0
   OR sales_amount <> quantity * price;


-- ============================================================
-- 15. Sales Fact: Date Sequence Consistency
-- ============================================================
-- Why:
--   Identify orders dated after their shipping or due dates.
--   NULL dates are not evaluated by these comparisons.
-- Expected result: no rows.

SELECT *
FROM gold_fact_sales
WHERE order_date > shipping_date
   OR order_date > due_date;
