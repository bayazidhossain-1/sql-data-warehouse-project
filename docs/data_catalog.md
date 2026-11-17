# Gold Layer Data Catalogue

The Gold layer provides three **MySQL views** for reporting and analysis: customer and product dimensions, and a sales fact view. These views read underlying data rather than storing separate copies.

Data types below follow the DDL and view definitions shared in this chat. Monetary columns remain `INT` unless you have changed them to `DECIMAL`.

## 1. `gold_dim_customers`

**Purpose:** Provides customer information enriched with ERP demographics and geographical details.

**Grain:** One row per customer, provided the customer join columns are unique.

| Column Name | Data Type | Description |
|---|---|---|
| `customer_key` | `BIGINT` | Generated customer dimension key, calculated using `ROW_NUMBER()`. |
| `customer_id` | `INT` | Customer identifier from the CRM source system. |
| `customer_number` | `VARCHAR(50)` | Alphanumeric customer identifier used to connect CRM and ERP customer records. |
| `first_name` | `VARCHAR(50)` | Customer’s first name. |
| `last_name` | `VARCHAR(50)` | Customer’s last name or family name. |
| `country` | `VARCHAR(50)` | Standardised country from ERP location data. Can be `NULL` when no location record matches. |
| `marital_status` | `VARCHAR(50)` | Standardised marital status, such as `Married`, `Single`, or `n/a`. |
| `gender` | `VARCHAR(50)` | Integrated gender value. Prioritises available CRM information and otherwise uses ERP, defaulting to `n/a`. |
| `birthdate` | `DATE` | Customer’s birth date from ERP. Can be `NULL` when missing, invalidated during cleaning, or unmatched. |
| `create_date` | `DATE` | Date the customer record was created in the source CRM system. |

**Sources:** `silver_crm_cust_info`, `silver_erp_cust_az12`, and `silver_erp_loc_a101`.

## 2. `gold_dim_products`

**Purpose:** Provides current product information enriched with ERP category attributes.

**Grain:** One row per current product, provided current product numbers and ERP category IDs are unique.

| Column Name | Data Type | Description |
|---|---|---|
| `product_key` | `BIGINT` | Generated product dimension key, calculated using `ROW_NUMBER()`. |
| `product_id` | `INT` | Product record identifier from the CRM source system. |
| `product_number` | `VARCHAR(50)` | Product business identifier used to match sales records to the product dimension. |
| `product_name` | `VARCHAR(50)` | Descriptive product name. |
| `category_id` | `VARCHAR(50)` | Category identifier used to match CRM products with ERP categories. |
| `category` | `VARCHAR(50)` | Broad product classification, such as Bikes or Components. |
| `subcategory` | `VARCHAR(50)` | More detailed classification within the product category. |
| `maintenance` | `VARCHAR(50)` | Source indicator of whether maintenance is required, such as Yes or No. |
| `cost` | `INT` | Product cost in whole monetary units. Missing source costs are replaced with zero in Silver. |
| `product_line` | `VARCHAR(50)` | Standardised product line: Mountain, Road, Other Sales, Touring, or `n/a`. |
| `start_date` | `DATE` | Effective start date of the current product version. |

**Sources:** `silver_crm_prd_info` and `silver_erp_px_cat_g1v2`.

**Selection rule:** Includes product versions where `prd_end_dt IS NULL`. Category attributes can be `NULL` when no ERP category matches.

## 3. `gold_fact_sales`

**Purpose:** Provides sales transactions linked to customer and product dimensions for analysing revenue, quantities, and sales trends.

**Grain:** One row per Silver sales record, provided each dimension join returns at most one match.

| Column Name | Data Type | Description |
|---|---|---|
| `order_number` | `VARCHAR(50)` | Sales order identifier. May repeat because an order can contain multiple sales records. |
| `product_key` | `BIGINT` | Key linking the sales record to `gold_dim_products.product_key`. `NULL` when no product matches. |
| `customer_key` | `BIGINT` | Key linking the sales record to `gold_dim_customers.customer_key`. `NULL` when no customer matches. |
| `order_date` | `DATE` | Date the sales order was placed. |
| `shipping_date` | `DATE` | Date the order was shipped. |
| `due_date` | `DATE` | Due date supplied by the sales source. Its precise business meaning requires source-system confirmation. |
| `sales_amount` | `INT` | Total sales amount for the source sales record, in whole monetary units. |
| `quantity` | `INT` | Number of product units associated with the sales record. |
| `price` | `INT` | Selling price per unit, in whole monetary units. |

**Sources:** `silver_crm_sales_details`, `gold_dim_products`, and `gold_dim_customers`.

## Relationships and implementation notes

| Fact Column | Dimension Column | Expected Relationship |
|---|---|---|
| `gold_fact_sales.customer_key` | `gold_dim_customers.customer_key` | Many sales records to one customer |
| `gold_fact_sales.product_key` | `gold_dim_products.product_key` | Many sales records to one current product |

- These relationships are logical; the views do not enforce foreign key constraints.
- Keys generated using `ROW_NUMBER()` can change when underlying dimension data changes.
- Historical sales are linked to the **current product dimension**, rather than the product version effective on the sale date.
- Currency is not identified by these view definitions; monetary amounts should not be labelled AUD or another currency without confirmation.

To verify the exact MySQL column types in your database:

```sql
DESCRIBE gold_dim_customers;
DESCRIBE gold_dim_products;
DESCRIBE gold_fact_sales;
```
