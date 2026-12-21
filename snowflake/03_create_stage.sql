USE ROLE ACCOUNTADMIN;
USE DATABASE procurement;
USE SCHEMA raw;

CREATE FILE FORMAT IF NOT EXISTS parquet_format
  TYPE = PARQUET;

CREATE STAGE IF NOT EXISTS adventureworks_stage
  STORAGE_INTEGRATION = azure_landing_int
  URL = 'azure://stsnowflakedbtjames.blob.core.windows.net/landing/raw/adventureworks/'
  FILE_FORMAT = parquet_format;

LIST @adventureworks_stage;