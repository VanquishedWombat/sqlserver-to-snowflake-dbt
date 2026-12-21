CREATE LOGIN adf_reader WITH PASSWORD = 'ChangeMe-StrongPassword1!';
GO
USE AdventureWorks;
GO
CREATE USER adf_reader FOR LOGIN adf_reader;
ALTER ROLE db_datareader ADD MEMBER adf_reader;
GO