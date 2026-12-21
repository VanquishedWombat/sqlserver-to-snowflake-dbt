-- 02_create_usp_supplier_spend_summary.sql
-- The "legacy" business logic to migrate: monthly supplier spend, in USD and GBP.
-- Session 13 rebuilds this in dbt and reconciles against its output.
--
-- Business rules (each one must be reproduced in dbt):
--   1. Spend = sum of PurchaseOrderDetail.LineTotal (OrderQty x UnitPrice).
--   2. Rejected orders (Status = 3) are excluded.
--      Status codes: 1 Pending, 2 Approved, 3 Rejected, 4 Complete.
--   3. Purchase orders carry no currency column, so they are treated as USD.
--   4. GBP = USD x Sales.CurrencyRate.AverageRate (USD -> GBP), using the latest
--      rate on or before the order date. If no earlier rate exists, the earliest
--      later rate is used instead.
--   5. Conversion happens per line, then lines are summed. LineTotal and
--      AverageRate are both MONEY, so each converted line is held to 4 decimal
--      places before summing. Totals are rounded to 2 dp at the end.
--   6. Months are calendar months of OrderDate.
--
-- Newer T-SQL used here:
--   CREATE OR ALTER (2016 SP1+): creates the procedure, or replaces it if it exists.
--   DATEFROMPARTS (2012+): builds a date from year, month and day.
--   OUTER APPLY (2005+): runs the subquery once per row, like a LEFT JOIN to a
--   correlated TOP (1) query.

USE AdventureWorks;
GO

CREATE OR ALTER PROCEDURE dbo.usp_SupplierSpendSummary
    @FromDate date = NULL,   -- optional: first order date to include
    @ToDate   date = NULL    -- optional: last order date to include
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        v.BusinessEntityID                                      AS VendorID,
        v.AccountNumber                                         AS VendorAccountNumber,
        v.Name                                                  AS VendorName,
        DATEFROMPARTS(YEAR(h.OrderDate), MONTH(h.OrderDate), 1) AS SpendMonth,
        COUNT(DISTINCT h.PurchaseOrderID)                       AS OrderCount,
        COUNT(*)                                                AS LineCount,
        CAST(SUM(d.LineTotal) AS decimal(19, 2))                AS SpendUSD,
        CAST(SUM(d.LineTotal * r.AverageRate) AS decimal(19, 2)) AS SpendGBP
    FROM Purchasing.PurchaseOrderHeader AS h
    JOIN Purchasing.PurchaseOrderDetail AS d
        ON d.PurchaseOrderID = h.PurchaseOrderID
    JOIN Purchasing.Vendor AS v
        ON v.BusinessEntityID = h.VendorID
    OUTER APPLY (
        SELECT TOP (1) cr.AverageRate
        FROM Sales.CurrencyRate AS cr
        WHERE cr.FromCurrencyCode = 'USD'
          AND cr.ToCurrencyCode   = 'GBP'
        ORDER BY
            -- rates on or before the order date come first ...
            CASE WHEN cr.CurrencyRateDate <= h.OrderDate THEN 0 ELSE 1 END,
            -- ... latest of those first ...
            CASE WHEN cr.CurrencyRateDate <= h.OrderDate THEN cr.CurrencyRateDate END DESC,
            -- ... otherwise the earliest later rate
            cr.CurrencyRateDate ASC
    ) AS r
    WHERE h.Status <> 3
      AND (@FromDate IS NULL OR h.OrderDate >= @FromDate)
      AND (@ToDate   IS NULL OR h.OrderDate <  DATEADD(day, 1, @ToDate))
    GROUP BY
        v.BusinessEntityID,
        v.AccountNumber,
        v.Name,
        DATEFROMPARTS(YEAR(h.OrderDate), MONTH(h.OrderDate), 1)
    ORDER BY
        VendorName,
        SpendMonth;
END;
GO

-- Try it
EXEC dbo.usp_SupplierSpendSummary;
GO
