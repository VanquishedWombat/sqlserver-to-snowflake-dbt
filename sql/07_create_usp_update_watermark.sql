USE AdventureWorks;
GO

CREATE OR ALTER PROCEDURE dbo.usp_update_watermark
    @table_name      sysname,
    @watermark_value datetime
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.etl_watermark
    SET    watermark_value = @watermark_value
    WHERE  table_name = @table_name;
END;
GO