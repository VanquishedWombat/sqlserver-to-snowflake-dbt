-- Rebuild of the legacy procedure dbo.usp_SupplierSpendSummary:
-- monthly spend per supplier in USD and GBP, rejected orders excluded,
-- rounded to 2 dp per vendor-month.

with lines as (
    select * from {{ ref('fct_purchase_order_lines') }}
    where status_code <> 3
),

vendors as (
    select * from {{ ref('dim_vendor') }}
)

select
    l.vendor_id,
    v.account_number                              as vendor_account_number,
    v.vendor_name,
    date_trunc('month', l.order_date)::date       as spend_month,
    count(distinct l.purchase_order_id)           as order_count,
    count(*)                                      as line_count,
    round(sum(l.line_total_usd), 2)               as spend_usd,
    round(sum(l.line_total_gbp), 2)               as spend_gbp
from lines as l
join vendors as v
    on v.vendor_id = l.vendor_id
group by
    l.vendor_id,
    v.account_number,
    v.vendor_name,
    date_trunc('month', l.order_date)::date