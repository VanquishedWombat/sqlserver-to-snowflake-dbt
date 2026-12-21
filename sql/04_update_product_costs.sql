-- 04_update_product_costs.sql
-- DO NOT RUN YET. This belongs to Session 12.
-- Run it between two dbt snapshot runs, so the snapshot records real cost history.
--
-- What it does, the way a legacy costing app would:
--   1. Raises StandardCost by @PctIncrease on 5 products that are still on sale.
--   2. Sets ModifiedDate explicitly (AdventureWorks has no trigger that does this).
--   3. Closes each product's open ProductCostHistory row and opens a new one.
--   4. Logs the change in recon.ProductCostChangeLog, the evidence for the README.
-- Running it again raises the same 5 products again, adding more history.
--
-- Newer T-SQL used here:
--   OUTPUT ... INTO (2005+): captures the before (deleted) and after (inserted)
--   values of an UPDATE.
--   SET XACT_ABORT ON: any error rolls back the whole transaction.

USE AdventureWorks;
GO

IF SCHEMA_ID('recon') IS NULL
    EXEC ('CREATE SCHEMA recon');
GO

IF OBJECT_ID('recon.ProductCostChangeLog') IS NULL
    CREATE TABLE recon.ProductCostChangeLog (
        ChangeID   int IDENTITY(1, 1) PRIMARY KEY,
        ProductID  int      NOT NULL,
        OldCost    money    NOT NULL,
        NewCost    money    NOT NULL,
        ChangedAt  datetime NOT NULL
    );
GO

SET XACT_ABORT ON;

DECLARE @PctIncrease decimal(5, 2) = 5.00;
DECLARE @Now datetime = GETDATE();
DECLARE @Changed TABLE (ProductID int, OldCost money, NewCost money);

BEGIN TRANSACTION;

    WITH picked AS (
        SELECT TOP (5) p.ProductID, p.StandardCost, p.ModifiedDate
        FROM Production.Product AS p
        WHERE p.StandardCost > 0
          AND p.SellEndDate IS NULL
          AND EXISTS (
              SELECT 1
              FROM Production.ProductCostHistory AS pch
              WHERE pch.ProductID = p.ProductID
                AND pch.EndDate IS NULL
          )
        ORDER BY p.ProductID
    )
    UPDATE picked
    SET StandardCost = ROUND(StandardCost * (1 + @PctIncrease / 100), 4),
        ModifiedDate = @Now
    OUTPUT inserted.ProductID, deleted.StandardCost, inserted.StandardCost
    INTO @Changed (ProductID, OldCost, NewCost);

    -- Close the current cost history rows
    UPDATE pch
    SET EndDate      = @Now,
        ModifiedDate = @Now
    FROM Production.ProductCostHistory AS pch
    JOIN @Changed AS c
        ON c.ProductID = pch.ProductID
    WHERE pch.EndDate IS NULL;

    -- Open new ones at the new cost
    INSERT INTO Production.ProductCostHistory
        (ProductID, StartDate, EndDate, StandardCost, ModifiedDate)
    SELECT ProductID, @Now, NULL, NewCost, @Now
    FROM @Changed;

    INSERT INTO recon.ProductCostChangeLog (ProductID, OldCost, NewCost, ChangedAt)
    SELECT ProductID, OldCost, NewCost, @Now
    FROM @Changed;

COMMIT TRANSACTION;

SELECT ProductID, OldCost, NewCost, @Now AS ChangedAt
FROM @Changed
ORDER BY ProductID;
GO