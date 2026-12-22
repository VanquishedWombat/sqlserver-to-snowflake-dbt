with source as (
    select * from {{ source('adventureworks', 'productcosthistory') }}
    qualify row_number() over (
        partition by "ProductID", "StartDate"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "ProductID"     as product_id,
        "StartDate"     as start_date,
        "EndDate"       as end_date,
        "StandardCost"  as standard_cost_usd,
        "ModifiedDate"  as modified_date,
        _loaded_at
    from source
)

select * from renamed