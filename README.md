# sqlserver-to-snowflake-dbt

Migrating a legacy SQL Server database to Snowflake via Azure Data Factory and ADLS Gen2, with the business logic rebuilt and reconciled in dbt.

The source is Microsoft's AdventureWorks sample (purchasing data) on SQL Server 2017 Express, running on a separate network (an Amazon WorkSpace) and reached from Azure through a self-hosted integration runtime.

## Status

| Stage | What it covers | Status |
| --- | --- | --- |
| 1. Legacy source and Azure | SQL Server source, legacy logic and baseline, Azure setup, Data Factory pipelines into the data lake | Done |
| 2. Snowflake and dbt core | External stage, RAW load, dbt sources, staging and intermediate models | Next |
| 3. Depth, proof and polish | Incremental fact table, SCD Type 2 snapshot, reconciliation against the legacy output, docs and lineage | To do |

## Architecture

```
SQL Server 2017 Express (AdventureWorks, on an Amazon WorkSpace)
        |
        |  self-hosted integration runtime (outbound HTTPS only, no inbound firewall rules)
        v
Azure Data Factory
        |
        |  Parquet
        v
ADLS Gen2  landing/raw/adventureworks/<schema>/<table>/
        |
        v
Snowflake (RAW)  -->  dbt (staging, intermediate, marts)     [Stage 2]
```

## Stage 1: what was built

### SQL Server side (`sql/`)

Run in this order against a fresh SQL Server instance:

| Script | Purpose |
| --- | --- |
| `01_restore_adventureworks.sql` | Restores AdventureWorks2017.bak as `AdventureWorks` |
| `02_create_usp_supplier_spend_summary.sql` | The "legacy" business logic to migrate: monthly supplier spend in USD and GBP. Business rules are documented in the script header |
| `03_capture_supplier_spend_baseline.sql` | Saves the legacy procedure's output to `recon.SupplierSpendBaseline` and prints control totals |
| `04_update_product_costs.sql` | Changes product costs the way a legacy costing app would. Run between dbt snapshot runs (Stage 3), not before |
| `05_create_adf_reader_login.sql` | Dedicated SQL login for Data Factory. Set a real password before running; the repo holds a placeholder only |
| `06_create_etl_watermark.sql` | Watermark table for incremental loads, one row per source table |
| `07_create_usp_update_watermark.sql` | Procedure Data Factory calls to move a watermark forward after a successful copy |
| `08_grant_adf_reader_execute.sql` | Lets the Data Factory login run the watermark procedure, and nothing else beyond read access |

`scripts/export_supplier_spend_baseline.ps1` exports the baseline to `data/reconciliation/supplier_spend_baseline.csv`, which becomes a dbt seed for the reconciliation test.

### Reconciliation baseline

Control totals from the legacy procedure. The dbt rebuild has to reproduce these.

| Rows | Orders | Lines | Spend USD | Spend GBP | Rows without GBP |
| --- | --- | --- | --- | --- | --- |
| 1,378 | 3,926 | 8,703 | 62,490,170.70 | 41,246,169.71 | 0 |

### Azure side

- **Resource group** `rg-snowflake-dbt-portfolio` (UK South), with a budget alert at 50% and 100% of USD 10 a month
- **Storage account** `stsnowflakedbtjames`, ADLS Gen2 (hierarchical namespace on), container `landing`
- **Data Factory** `adf-snowflake-dbt-james`
  - Self-hosted integration runtime `ir-workspace-sqlserver` on the WorkSpace, next to SQL Server
  - Linked services `ls_sqlserver_adventureworks` (SQL login `adf_reader`) and `ls_adls_landing`
  - Generic, parameterised datasets: `ds_sql_table` (schema and table as parameters) and `ds_adls_parquet` (folder path as a parameter)

### Pipelines

**`pl_copy_dimensions`**: full load of eight reference tables (vendors, products, categories, cost history, currencies, exchange rates). A ForEach loops over a table list held as a pipeline parameter, so adding a table means adding one line, not building another pipeline.

**`pl_copy_purchase_orders_incremental`**: incremental load of purchase order headers and lines using a `ModifiedDate` watermark. For each table:

1. Look up the last watermark from `dbo.etl_watermark`
2. Look up the newest `ModifiedDate` in the source
3. Copy only rows in between, into a run-stamped folder (`yyyyMMdd_HHmmss`)
4. On success only, save the new watermark

Tested: the first run loads everything; a second run with no source changes copies zero rows.

## Design notes

- **Clean build, not migration history.** The scripts in `sql/` build the source correctly from scratch, in order. A bug found during the build (below) was fixed in the original scripts rather than with a follow-up patch script. On a live estate the opposite applies: deployed objects are changed with forward-only migration scripts, never by editing history.
- **Watermarks take the source column's data type.** The watermark was first created as `datetime2(7)`. AdventureWorks `ModifiedDate` columns are `datetime`, and the second incremental run failed when the seven-decimal watermark could not convert back. The watermark is now `datetime`, matching the column it tracks.
- **Least privilege.** Data Factory uses its own login with read access plus execute on one procedure.
- **Deletes are not captured.** A watermark load only sees inserts and updates. Handling deletes would need soft deletes or SQL Server Change Tracking. Change Data Capture is not an option on Express, which has no SQL Server Agent.
- **Transformation belongs in dbt.** Data Factory only moves data; no mapping data flows are used.

## Still to add

- Export of the Data Factory pipeline definitions (JSON) into this repo
- An If Condition to skip the copy when nothing has changed, so empty runs leave no empty folders
- Stage 2 and 3 work: Snowflake setup SQL, the dbt project, lineage graph and reconciliation result