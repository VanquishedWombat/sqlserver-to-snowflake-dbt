with source as (
    select * from {{ source('adventureworks', 'productvendor') }}
    qualify row_number() over (
        partition by "ProductID", "BusinessEntityID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "ProductID"         as product_id,
        "BusinessEntityID"  as vendor_id,
        "AverageLeadTime"   as average_lead_time_days,
        "StandardPrice"     as standard_price_usd,
        "LastReceiptCost"   as last_receipt_cost_usd,
        "LastReceiptDate"   as last_receipt_date,
        "MinOrderQty"       as min_order_qty,
        "MaxOrderQty"       as max_order_qty,
        "OnOrderQty"        as on_order_qty,
        "UnitMeasureCode"   as unit_measure_code,
        "ModifiedDate"      as modified_date,
        _loaded_at
    from source
)

select * from renamed