USE ROLE ACCOUNTADMIN;

CREATE STORAGE INTEGRATION IF NOT EXISTS azure_landing_int
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'AZURE'
  ENABLED = TRUE
  AZURE_TENANT_ID = 'your_tenant_id'
  STORAGE_ALLOWED_LOCATIONS = ('azure://stsnowflakedbtjames.blob.core.windows.net/landing/raw/adventureworks/');

DESC STORAGE INTEGRATION azure_landing_int;