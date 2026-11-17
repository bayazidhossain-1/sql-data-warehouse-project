# Sales Data Warehouse | MySQL

A SQL portfolio project that consolidates CRM and ERP data into a layered data warehouse for reporting and analysis.

The project implements a Bronze, Silver, and Gold architecture using MySQL, with documented transformations, data quality checks, and a star schema exposed through views.

**Author:** Bayazid Hossain  
**Database:** MySQL 8.0+  
**Learning Reference:** Data with Baraa’s SQL Data Warehouse Project

## Project Overview

This project demonstrates the complete workflow of building a sales data warehouse:

- Ingesting six CSV datasets from CRM and ERP source systems.
- Cleaning and standardising data in the Silver layer.
- Integrating customer and product information across sources.
- Creating customer and product dimensions and a sales fact view.
- Validating data quality and integration results.
- Documenting the architecture, data flow, and analytical model.

The warehouse supports further analysis of customer behaviour, product performance, and sales trends.

## Data Architecture

![Data Warehouse Architecture](docs/data_architecture.png)

The architecture separates source ingestion, data preparation, and analytical consumption.

| Stage | Purpose | Project Implementation |
|---|---|---|
| Sources | Supply operational data | Six CRM and ERP CSV files |
| Bronze | Retain source data with minimal ingestion processing | Six tables loaded using `LOAD DATA LOCAL INFILE` |
| Silver | Clean and standardise data | Six tables populated through SQL transformations |
| Gold | Present integrated, business-ready data | Two dimension views and one sales fact view |
| Consumption | Use warehouse data for analysis | SQL queries and potential future BI applications |

All database objects reside in `DataWarehouse`. The prefixes `bronze_`, `silver_`, and `gold_` identify their layers.

**Diagram context:** The diagram follows the course architecture. This repository implements it in MySQL, despite the SQL Server logo shown. BI, machine learning, and aggregated outputs represent potential extensions rather than completed deliverables.

## Source Datasets

| Source System | File | Description |
|---|---|---|
| CRM | `cust_info.csv` | Customer identifiers and profile information |
| CRM | `prd_info.csv` | Product attributes and version dates |
| CRM | `sales_details.csv` | Sales transactions, dates, quantities, and amounts |
| ERP | `CUST_AZ12.csv` | Customer birth dates and gender |
| ERP | `LOC_A101.csv` | Customer locations |
| ERP | `PX_CAT_G1V2.csv` | Product categories and maintenance attributes |

## Data Processing

### Bronze: Source Ingestion

- Creates source-aligned tables for the six datasets.
- Imports CSV files using `LOAD DATA LOCAL INFILE`.
- Represents empty numeric and date fields as `NULL`.
- Supports full refreshes by truncating target tables before reloading.
- Leaves business cleansing and deduplication to Silver.

### Silver: Data Preparation

- Removes customer records with missing IDs and selects the latest customer record.
- Trims unnecessary spaces and standardises descriptive values.
- Extracts product and category identifiers.
- Calculates product version end dates.
- Converts sales date values into date columns.
- Corrects sales amounts and prices according to defined business rules.
- Replaces future birth dates with `NULL`.
- Standardises ERP customer identifiers, gender, and country values.

### Gold: Data Integration

- Combines customer profiles with ERP demographics and locations.
- Prioritises CRM gender information and uses ERP as a fallback.
- Enriches current products with category attributes.
- Links sales records to customer and product dimension keys.
- Renames columns for business use.

## Gold Layer Model

The Gold layer follows a star schema built with MySQL views.

| View | Purpose | Expected Grain |
|---|---|---|
| `gold_dim_customers` | Customer profiles enriched with demographic and location information | One row per customer |
| `gold_dim_products` | Current product information enriched with category attributes | One row per current product |
| `gold_fact_sales` | Sales records linked to customer and product dimensions | One row per Silver sales record |

### Relationships

| Fact Column | Dimension Column | Relationship |
|---|---|---|
| `gold_fact_sales.customer_key` | `gold_dim_customers.customer_key` | Many-to-one |
| `gold_fact_sales.product_key` | `gold_dim_products.product_key` | Many-to-one |

The sales fact exposes order, shipping, and due dates, together with sales amount, quantity, and unit price.

## Data Quality Checks

Validation scripts check:

- Dimension key and business identifier uniqueness.
- Required identifiers and standardised values.
- Missing customer, product, and category matches.
- Row counts before and after integration.
- Sales amount and quantity reconciliation.
- Sales calculation consistency.
- Date sequence consistency.

Checks include their purpose and expected results. Exception queries identify records requiring investigation.

## Tools

| Tool | Purpose |
|---|---|
| MySQL 8.0+ | Database development, transformations, window functions, and views |
| MySQL Workbench | SQL development and execution |
| Git and GitHub | Version control and documentation |
| draw.io | Architecture, data flow, and data model diagrams |

## Running the Project

1. Create the `DataWarehouse` database.
2. Execute the Bronze DDL script.
3. Update the source CSV paths in the Bronze loading script.
4. Enable `LOCAL INFILE` on both MySQL Server and the client.
5. Load the six source files and review warnings and row counts.
6. Create the Silver tables.
7. Execute the Silver transformation scripts and quality checks.
8. Create the Gold customer and product views.
9. Create the Gold sales fact view.
10. Execute the Gold quality checks.

**Full refresh:** Loading scripts that use `TRUNCATE` remove existing rows before reloading. Execute them only when intentionally replacing the previous load.

**MySQL adaptation:** Bronze file loading runs as a standalone SQL script because MySQL does not permit `LOAD DATA` inside stored procedures.

## Documentation

- [Data Architecture](docs/data_architecture.png)
- [Gold Layer Data Catalogue](docs/data_catalog.md)

Additional project documentation covers transformation rules, data flow, the star schema, and quality validation.

## Scope and Limitations

- Gold objects are views and do not store separate copies of the data.
- Dimension keys use `ROW_NUMBER()` and can change when the underlying records change.
- Sales are linked to current product attributes rather than historical product versions.
- Dimension relationships are validated through SQL checks rather than foreign key constraints on views.
- Source currency requires confirmation before monetary values are labelled with a currency.
- Dedicated BI dashboards and machine learning models are outside the completed project scope.

## Skills Demonstrated

- Layered data warehouse design.
- SQL-based data ingestion and transformation.
- Data profiling, cleansing, and standardisation.
- Integration of CRM and ERP datasets.
- Dimensional modelling and analytical views.
- Data quality validation and reconciliation.
- SQL Server-to-MySQL adaptation.
- Technical documentation and version control.

## Acknowledgements

Developed while following Data with Baraa’s SQL Data Warehouse Project. The original SQL Server implementation was adapted to MySQL as part of my learning and portfolio development.

## License

This project is licensed under the [MIT License](License).

## About the Author

**Bayazid Hossain**

Bachelor of Information Technology student at VIT Sydney, building practical skills in SQL, data warehousing, and analytics, with the goal of starting a career as a Data Analyst.

[GitHub Profile](https://github.com/bayazidhossain-1)
