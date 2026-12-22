with source as (
    select * from {{ source('adventureworks', 'currency') }}
),

renamed as (
    select
        "CurrencyCode"  as currency_code,
        "Name"          as currency_name,
        "ModifiedDate"  as modified_date,
        _loaded_at
    from source
)

select * from renamed