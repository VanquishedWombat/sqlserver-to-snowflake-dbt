-- 01_restore_adventureworks.sql
-- Restores the AdventureWorks 2017 OLTP sample as the legacy source database.
--
-- Backup:  https://github.com/Microsoft/sql-server-samples/releases/download/adventureworks/AdventureWorks2017.bak
-- Target:  SQL Server 2017 Express, instance .\SQLEXPRESS
--
-- Before running: copy AdventureWorks2017.bak into the instance's Backup folder,
-- so the SQL Server service account can read it.
-- The restore fails if a database called AdventureWorks already exists.
-- To rebuild over it on purpose, add REPLACE to the WITH list.

USE master;
GO

-- Optional: list the logical file names stored in the backup
-- RESTORE FILELISTONLY
-- FROM DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL14.SQLEXPRESS\MSSQL\Backup\AdventureWorks2017.bak';

RESTORE DATABASE AdventureWorks
FROM DISK = N'C:\temp\AdventureWorks2017.bak'
WITH
    MOVE N'AdventureWorks2017'     TO N'C:\Program Files\Microsoft SQL Server\MSSQL14.SQLEXPRESS\MSSQL\DATA\AdventureWorks.mdf',
    MOVE N'AdventureWorks2017_log' TO N'C:\Program Files\Microsoft SQL Server\MSSQL14.SQLEXPRESS\MSSQL\DATA\AdventureWorks_log.ldf',
    RECOVERY,
    STATS = 10;
GO

-- Check the purchasing tables have rows
USE AdventureWorks;
GO

SELECT 'Purchasing.Vendor' AS table_name, COUNT(*) AS row_count FROM Purchasing.Vendor
UNION ALL SELECT 'Purchasing.PurchaseOrderHeader', COUNT(*) FROM Purchasing.PurchaseOrderHeader
UNION ALL SELECT 'Purchasing.PurchaseOrderDetail', COUNT(*) FROM Purchasing.PurchaseOrderDetail;
GO