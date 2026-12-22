with source as (
    select * from {{ source('adventureworks', 'purchaseorderheader') }}
    qualify row_number() over (
        partition by "PurchaseOrderID"
        order by "ModifiedDate" desc, _loaded_at desc
    ) = 1
),

renamed as (
    select
        "PurchaseOrderID"  as purchase_order_id,
        "RevisionNumber"   as revision_number,
        "Status"           as status_code,
        "EmployeeID"       as employee_id,
        "VendorID"         as vendor_id,
        "ShipMethodID"     as ship_method_id,
        "OrderDate"        as order_date,
        "ShipDate"         as ship_date,
        "SubTotal"         as subtotal_usd,
        "TaxAmt"           as tax_amount_usd,
        "Freight"          as freight_usd,
        "TotalDue"         as total_due_usd,
        "ModifiedDate"     as modified_date,
        _loaded_at
    from source
)

select * from renamed