-- 03_capture_supplier_spend_baseline.sql
-- Saves the legacy procedure's output as the reconciliation baseline.
-- Run after 02. Rerun it if purchase order data changes (e.g. after Session 6
-- tests), so the baseline always matches the data being migrated.
--
-- Newer T-SQL used here:
--   DROP TABLE IF EXISTS (2016+): drops the table only if it is there.
--   INSERT ... EXEC (2000+): stores a procedure's result set in a table.

USE AdventureWorks;
GO

IF SCHEMA_ID('recon') IS NULL
    EXEC ('CREATE SCHEMA recon');
GO

DROP TABLE IF EXISTS recon.SupplierSpendBaseline;
GO

CREATE TABLE recon.SupplierSpendBaseline (
    VendorID            int            NOT NULL,
    VendorAccountNumber nvarchar(15)   NOT NULL,
    VendorName          nvarchar(50)   NOT NULL,
    SpendMonth          date           NOT NULL,
    OrderCount          int            NOT NULL,
    LineCount           int            NOT NULL,
    SpendUSD            decimal(19, 2) NOT NULL,
    SpendGBP            decimal(19, 2) NULL,
    CapturedAt          datetime2(0)   NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_SupplierSpendBaseline PRIMARY KEY (VendorID, SpendMonth)
);
GO

INSERT INTO recon.SupplierSpendBaseline
    (VendorID, VendorAccountNumber, VendorName, SpendMonth,
     OrderCount, LineCount, SpendUSD, SpendGBP)
EXEC dbo.usp_SupplierSpendSummary;
GO

-- Control totals: note these down; the dbt rebuild must match them
SELECT
    COUNT(*)        AS BaselineRows,
    SUM(OrderCount) AS Orders,
    SUM(LineCount)  AS Lines,
    SUM(SpendUSD)   AS TotalSpendUSD,
    SUM(SpendGBP)   AS TotalSpendGBP,
    SUM(CASE WHEN SpendGBP IS NULL THEN 1 ELSE 0 END) AS RowsWithoutGBP
FROM recon.SupplierSpendBaseline;
GO