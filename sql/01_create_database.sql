/* =====================================================================
   Earth 2.0 - Stage 8: SQL layer
   01_create_database.sql
   Creates the database and three schemas:
     stg - raw copies of the CSV files (loaded as-is)
     dw  - cleaned star schema (keys, types, derived columns)
     qa  - data quality tests
   Run once in SSMS (connected to your SQL Server Express instance).
   ===================================================================== */
USE master;
GO

IF DB_ID(N'Earth20') IS NULL
    CREATE DATABASE Earth20;
GO

USE Earth20;
GO

IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw');
IF SCHEMA_ID(N'qa')  IS NULL EXEC (N'CREATE SCHEMA qa');
GO

SELECT name AS schema_name
FROM sys.schemas
WHERE name IN (N'stg', N'dw', N'qa');
GO
