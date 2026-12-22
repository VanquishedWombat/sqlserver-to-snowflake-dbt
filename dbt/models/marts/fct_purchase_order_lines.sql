{{
    config(
        materialized = 'incremental',
        unique_key = 'purchase_order_detail_id',
        incremental_strategy = 'merge',
        on_schema_change = 'append_new_columns'
    )
}}

select
    purchase_order_detail_id,
    purchase_order_id,
    vendor_id,
    product_id,
    order_date,
    status_code,
    order_qty,
    unit_price_usd,
    line_total_usd,
    rate_date,
    usd_to_gbp_rate,
    is_fallback_rate,
    line_total_gbp,
    _loaded_at
from {{ ref('int_purchase_order_lines_gbp') }}

{% if is_incremental() %}
where _loaded_at > (select max(_loaded_at) from {{ this }})
{% endif %}