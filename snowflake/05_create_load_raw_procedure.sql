USE ROLE ACCOUNTADMIN;
USE SCHEMA procurement.raw;

CREATE OR REPLACE PROCEDURE load_raw_table(src_schema STRING, src_table STRING)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  tgt  STRING DEFAULT src_table;
  path STRING DEFAULT '@adventureworks_stage/' || src_schema || '/' || src_table || '/';
BEGIN
  EXECUTE IMMEDIATE
    'CREATE TABLE IF NOT EXISTS ' || tgt || ' USING TEMPLATE (
       SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
       FROM TABLE(INFER_SCHEMA(LOCATION => ''' || path || ''',
                               FILE_FORMAT => ''parquet_format'')))';

  EXECUTE IMMEDIATE
    'ALTER TABLE ' || tgt || ' ADD COLUMN IF NOT EXISTS _loaded_at TIMESTAMP_LTZ';

  EXECUTE IMMEDIATE
    'COPY INTO ' || tgt || ' FROM ' || path || '
       FILE_FORMAT = (FORMAT_NAME = ''parquet_format'')
       MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
	   PATTERN = ''.*[.]parquet''
       INCLUDE_METADATA = (_loaded_at = METADATA$START_SCAN_TIME)';

  RETURN 'Loaded ' || tgt;
END;
$$;