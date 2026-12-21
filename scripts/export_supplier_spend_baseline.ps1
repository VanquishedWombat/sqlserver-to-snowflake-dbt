# export_supplier_spend_baseline.ps1
# Exports recon.SupplierSpendBaseline to data\reconciliation\supplier_spend_baseline.csv
# in the repo, so it can become a dbt seed for the Session 13 reconciliation test.
# Run after 03_capture_supplier_spend_baseline.sql.
#
# Dates are written as yyyy-mm-dd and amounts as plain text, so the file does not
# depend on the WorkSpace's regional settings. UTF-8 without a byte order mark.

$server   = '.\SQLEXPRESS'
$database = 'AdventureWorks'

$repoRoot = Split-Path -Parent $PSScriptRoot
$outDir   = Join-Path $repoRoot 'data\reconciliation'
$outFile  = Join-Path $outDir 'supplier_spend_baseline.csv'

$query = @"
SELECT
    VendorID,
    VendorAccountNumber,
    VendorName,
    CONVERT(char(10), SpendMonth, 23)   AS SpendMonth,
    OrderCount,
    LineCount,
    CONVERT(varchar(30), SpendUSD)      AS SpendUSD,
    CONVERT(varchar(30), SpendGBP)      AS SpendGBP
FROM recon.SupplierSpendBaseline
ORDER BY VendorID, SpendMonth;
"@

$connection = New-Object System.Data.SqlClient.SqlConnection "Server=$server;Database=$database;Integrated Security=True"
$adapter    = New-Object System.Data.SqlClient.SqlDataAdapter $query, $connection
$table      = New-Object System.Data.DataTable
[void]$adapter.Fill($table)

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$lines = $table.Rows |
    Select-Object -Property ($table.Columns.ColumnName) |
    ConvertTo-Csv -NoTypeInformation

[System.IO.File]::WriteAllLines($outFile, $lines, (New-Object System.Text.UTF8Encoding $false))

Write-Host "Wrote $($table.Rows.Count) rows to $outFile"