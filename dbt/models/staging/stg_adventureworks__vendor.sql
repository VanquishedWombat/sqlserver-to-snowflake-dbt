with source as (
    select * from {{ source('adventureworks', 'vendor') }}
    qualify row_number() over (
        partition by "BusinessEntityID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "BusinessEntityID"         as vendor_id,
        "AccountNumber"            as account_number,
        "Name"                     as vendor_name,
        "CreditRating"             as credit_rating,
        "PreferredVendorStatus"    as is_preferred_vendor,
        "ActiveFlag"               as is_active,
        "PurchasingWebServiceURL"  as purchasing_web_service_url,
        "ModifiedDate"             as modified_date,
        _loaded_at
    from source
)

select * from renamed