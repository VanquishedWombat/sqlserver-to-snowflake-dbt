with lines as (
    select
        d.purchase_order_detail_id,
        d.purchase_order_id,
        h.vendor_id,
        h.order_date,
        h.status_code,
        d.product_id,
        d.order_qty,
        d.unit_price_usd,
        d.line_total_usd,
        greatest(d._loaded_at, h._loaded_at) as _loaded_at        
    from {{ ref('stg_adventureworks__purchaseorderdetail') }} as d
    join {{ ref('stg_adventureworks__purchaseorderheader') }} as h
        on h.purchase_order_id = d.purchase_order_id
),

rates as (
    select * from {{ ref('int_usd_gbp_rates') }}
),

first_rate as (
    select currency_rate_date, usd_to_gbp_rate
    from rates
    order by currency_rate_date
    limit 1
),

-- Latest rate on or before the order date
matched as (
    select
        l.*,
        r.currency_rate_date as matched_rate_date,
        r.usd_to_gbp_rate    as matched_rate
    from lines as l
    asof join rates as r
        match_condition (l.order_date >= r.currency_rate_date)
)

select
    m.purchase_order_detail_id,
    m.purchase_order_id,
    m.vendor_id,
    m.order_date,
    m.status_code,
    m.product_id,
    m.order_qty,
    m.unit_price_usd,
    m.line_total_usd,
    -- No earlier rate means the order predates all rates: use the earliest one
    coalesce(m.matched_rate_date, f.currency_rate_date) as rate_date,
    coalesce(m.matched_rate, f.usd_to_gbp_rate)         as usd_to_gbp_rate,
    m.matched_rate is null                              as is_fallback_rate,
    {{ to_gbp('m.line_total_usd', 'coalesce(m.matched_rate, f.usd_to_gbp_rate)') }} as line_total_gbp,
    m._loaded_at  
from matched as m
cross join first_rate as f