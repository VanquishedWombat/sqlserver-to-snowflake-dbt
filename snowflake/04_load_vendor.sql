USE ROLE ACCOUNTADMIN;
USE WAREHOUSE portfolio_wh;
USE SCHEMA procurement.raw;

CREATE TABLE IF NOT EXISTS vendor
  USING TEMPLATE (
    SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
    FROM TABLE(INFER_SCHEMA(
      LOCATION => '@adventureworks_stage/Purchasing/Vendor/',
      FILE_FORMAT => 'parquet_format'))
  );

ALTER TABLE vendor ADD COLUMN IF NOT EXISTS _loaded_at TIMESTAMP_LTZ;

COPY INTO vendor
  FROM @adventureworks_stage/Purchasing/Vendor/
  FILE_FORMAT = (FORMAT_NAME = 'parquet_format')
  MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
  INCLUDE_METADATA = (_loaded_at = METADATA$START_SCAN_TIME);

SELECT COUNT(*) FROM vendor;