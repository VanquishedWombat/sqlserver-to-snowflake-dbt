with source as (
    select * from {{ source('adventureworks', 'purchaseorderdetail') }}
    qualify row_number() over (
        partition by "PurchaseOrderDetailID"
        order by "ModifiedDate" desc, _loaded_at desc
    ) = 1
),

renamed as (
    select
        "PurchaseOrderID"        as purchase_order_id,
        "PurchaseOrderDetailID"  as purchase_order_detail_id,
        "DueDate"                as due_date,
        "OrderQty"               as order_qty,
        "ProductID"              as product_id,
        "UnitPrice"              as unit_price_usd,
        "LineTotal"              as line_total_usd,
        "ReceivedQty"            as received_qty,
        "RejectedQty"            as rejected_qty,
        "StockedQty"             as stocked_qty,
        "ModifiedDate"           as modified_date,
        _loaded_at
    from source
)

select * from renamed