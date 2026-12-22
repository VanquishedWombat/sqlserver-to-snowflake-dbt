# sqlserver-to-snowflake-dbt

Migrating a legacy SQL Server database to Snowflake via Azure Data Factory and ADLS Gen2, with the business logic rebuilt in dbt and reconciled to the penny against the legacy output.

The source is Microsoft's AdventureWorks sample (purchasing data) on SQL Server 2017 Express, running on a separate network (an Amazon WorkSpace standing in for an on-premises server) and reached from Azure through a self-hosted integration runtime.

## At a glance

Blue cylinders are where the data rests. Orange boxes are the data movements between them.

```mermaid
%%{init: {"themeVariables": {"fontSize": "18px"}, "flowchart": {"wrappingWidth": 420}}}%%
flowchart TB
    A[("<b>On-premises SQL Server 2017</b><br/>AdventureWorks purchasing")]
    M1(["<b>Azure Data Factory</b><br/>self-hosted integration runtime<br/>full and incremental loads"])
    B[("<b>Azure Data Lake Storage Gen2</b><br/>Parquet files")]
    M2(["<b>Snowflake storage integration</b><br/>external stage, COPY INTO"])
    C[("<b>Snowflake RAW</b><br/>source tables as loaded")]
    M3(["<b>dbt</b><br/>staging, tests, snapshot, marts"])
    D[("<b>Snowflake models</b><br/>supplier spend, reconciled<br/>to the legacy output")]

    A --> M1 --> B --> M2 --> C --> M3 --> D

    classDef store fill:#eef4fb,stroke:#3b6ea8,stroke-width:2px,color:#111
    classDef move fill:#fff3e0,stroke:#d97706,stroke-width:3px,color:#111
    class A,B,C,D store
    class M1,M2,M3 move
```

1. **On-premises to Azure.** Data Factory reaches SQL Server through a self-hosted integration runtime, which only makes outbound HTTPS calls, so no inbound firewall rules are needed. Reference tables reload in full; purchase orders load incrementally against a `ModifiedDate` watermark.
2. **Azure to Snowflake.** A storage integration gives Snowflake read-only access to the data lake, and `COPY INTO` loads the Parquet files into RAW. Row counts match SQL Server on all ten tables.
3. **Inside Snowflake.** dbt builds tested staging models, an incremental fact table, an SCD Type 2 snapshot and the supplier spend mart, which a dbt test reconciles to the legacy stored procedure's output.

## Results

| Check | Result |
| --- | --- |
| Row counts, SQL Server vs Snowflake RAW | 10 of 10 tables match |
| Supplier spend, dbt mart vs legacy procedure | 1,378 of 1,378 vendor-months match on every count and amount ($62,490,170.70, £41,246,169.71) |
| Incremental purchase order load | Second run with no source changes copies 0 rows |
| SCD Type 2 snapshot | A cost change made in SQL Server appears as closed and current versions, dated from the source |

## Repository layout

| Folder | Contents |
| --- | --- |
| `sql/` | SQL Server scripts, run in order: restore, legacy procedure, baseline capture, cost update, Data Factory login, watermark table and procedure |
| `scripts/` | PowerShell export of the legacy baseline to CSV |
| `data/reconciliation/` | The legacy baseline as captured from SQL Server |
| `snowflake/` | Warehouse, storage integration, stage, RAW load procedure, row count check, dbt role |
| `dbt/` | The dbt project |

## The legacy logic

`sql/02_create_usp_supplier_spend_summary.sql` is the stored procedure being migrated: monthly spend per supplier in USD and GBP. Its business rules are listed in the script header and reproduced in dbt:

- Rejected purchase orders (status 3) are excluded
- Purchase orders are treated as USD
- GBP uses the latest USD-to-GBP rate on or before the order date, falling back to the earliest rate when none is earlier
- Each line is converted and held to 4 decimal places before summing; vendor-month totals are rounded to 2

## Azure Data Factory

- Self-hosted integration runtime `ir-workspace-sqlserver` on the WorkSpace, next to SQL Server
- Least-privilege SQL login: read access plus execute on the watermark procedure only
- Generic, parameterised datasets: `ds_sql_table` (schema and table) and `ds_adls_parquet` (folder path)

**`pl_copy_dimensions`**: full load of eight reference tables. A ForEach loops over a table list held as a pipeline parameter, so adding a table is one line, not another pipeline.

**`pl_copy_purchase_orders_incremental`**: for each purchase order table, look up the last watermark, look up the newest `ModifiedDate`, and only if it has moved, copy the rows in between to a run-stamped folder and save the new watermark.

## Snowflake load

- A storage integration (Entra ID app consent plus the Storage Blob Data Reader role) and an external stage over the data lake
- A reusable procedure, `load_raw_table`, creates each RAW table from the Parquet file's own schema and runs `COPY INTO`, adding a `_loaded_at` timestamp
- `COPY INTO` tracks the files it has loaded, so reruns are safe

## dbt project

| Layer | Models | Built as |
| --- | --- | --- |
| Staging | One per RAW table: renamed columns, latest version of each row | Views |
| Intermediate | USD-to-GBP rates; purchase order lines with the GBP conversion | Views |
| Marts | `dim_vendor`, `dim_product`, `fct_purchase_order_lines` (incremental merge), `fct_supplier_spend_monthly` | Tables |
| Snapshot | `snap_product_cost`, SCD Type 2 history of product costs | Table |

- **Tests:** unique and not-null keys, composite keys (`dbt_utils`), relationships between tables, accepted values, source freshness, and a singular test comparing the supplier spend mart with the legacy baseline seed.
- **Macro:** `to_gbp` holds the legacy conversion and rounding rule in one place.
- **Seed:** the legacy procedure's output, frozen before migration, so the proof travels with the repo.

## Design notes

- **Clean build, not migration history.** Scripts build the source correctly from scratch, in order. A bug found during the build was fixed in the original scripts; a live estate would get forward-only migration scripts instead.
- **Watermarks take the source column's data type.** A `datetime2(7)` watermark against `datetime` columns broke the second incremental run.
- **Empty runs write nothing.** An If Condition skips the copy when the watermark hasn't moved, and the Snowflake load only reads `*.parquet`, because ADLS Gen2 folders appear as 0-byte entries.
- **RAW is append-only.** Every load is kept as an audit trail; staging selects the latest version of each row. Deletes in the source are not detected.
- **ASOF JOIN.** The legacy correlated `TOP (1)` rate lookup became a single Snowflake `ASOF JOIN`, and an `is_fallback_rate` flag now shows the 14 lines that used the fallback rule.
- **Reconcile at the same rounding grain.** Summing unrounded lines differed from the legacy total by $1.78; rounding per vendor-month, as the procedure does, matched exactly.
- **Data Factory moves data; dbt transforms it.** No mapping data flows are used.

## Still to add

- Data Factory pipeline definitions (JSON) in an `adf/` folder
- Scheduling: a Data Factory trigger, the Snowflake load called from the pipeline, and a dbt job
- CI: run `dbt build` on every pull request