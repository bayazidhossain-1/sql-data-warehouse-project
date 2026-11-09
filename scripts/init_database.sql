 /*
===============================================================================
Create Data Warehouse Database
===============================================================================
Script Purpose:
    This script creates a database named 'DataWarehouse' if it does not
    already exist and selects it for subsequent SQL statements.

    The database uses the utf8mb4 character set and the
    utf8mb4_0900_ai_ci collation to support Unicode text with
    case-insensitive and accent-insensitive comparisons.

Layer Organisation:
    Tables and views will use prefixes to identify their warehouse layer:
        - bronze_ : Raw source data
        - silver_ : Cleaned and standardised data
        - gold_   : Business-ready data for reporting and analysis

Notes:
    If the database already exists, its existing data and configuration
    are preserved. This script does not drop or recreate the database.
===============================================================================
*/

-- Create the database if it does not already exist.
CREATE DATABASE IF NOT EXISTS DataWarehouse
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

-- Select the database for subsequent statements.
USE DataWarehouse;
