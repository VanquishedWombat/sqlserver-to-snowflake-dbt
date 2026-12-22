with vendor_month as (
    select
        vendor_id,
        date_trunc('month', order_date)  as spend_month,
        round(sum(line_total_usd), 2)    as spend_usd,
        round(sum(line_total_gbp), 2)    as spend_gbp
    from {{ ref('int_purchase_order_lines_gbp') }}
    where status_code <> 3
    group by vendor_id, date_trunc('month', order_date)
)

select
    count(*)        as baseline_rows,
    sum(spend_usd)  as total_spend_usd,
    sum(spend_gbp)  as total_spend_gbp
from vendor_month