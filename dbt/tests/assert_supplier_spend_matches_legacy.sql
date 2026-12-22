-- Fails if the dbt mart and the legacy procedure's output differ in any way:
-- a vendor-month missing on either side, or any count or amount different.

with dbt_mart as (
    select * from {{ ref('fct_supplier_spend_monthly') }}
),

legacy as (
    select * from {{ ref('legacy_supplier_spend_baseline') }}
)

select
    coalesce(d.vendor_id, l.vendorid)       as vendor_id,
    coalesce(d.spend_month, l.spendmonth)   as spend_month,
    d.order_count,  l.ordercount,
    d.line_count,   l.linecount,
    d.spend_usd,    l.spendusd,
    d.spend_gbp,    l.spendgbp
from dbt_mart as d
full outer join legacy as l
    on  l.vendorid   = d.vendor_id
    and l.spendmonth = d.spend_month
where d.vendor_id is null
   or l.vendorid is null
   or d.order_count <> l.ordercount
   or d.line_count  <> l.linecount
   or d.spend_usd   <> l.spendusd
   or d.spend_gbp   <> l.spendgbp