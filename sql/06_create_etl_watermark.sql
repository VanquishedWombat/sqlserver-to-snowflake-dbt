USE AdventureWorks;
GO

CREATE TABLE dbo.etl_watermark (
    table_name      sysname      NOT NULL PRIMARY KEY,
    watermark_value datetime NOT NULL
);

INSERT INTO dbo.etl_watermark (table_name, watermark_value)
VALUES ('Purchasing.PurchaseOrderHeader', '1900-01-01'),
       ('Purchasing.PurchaseOrderDetail', '1900-01-01');

