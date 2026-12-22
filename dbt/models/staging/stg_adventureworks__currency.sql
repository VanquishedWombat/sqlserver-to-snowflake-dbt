with source as (
    select * from {{ source('adventureworks', 'currency') }}
    qualify row_number() over (
        partition by "CurrencyCode"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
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