with source as (
    select * from {{ source('adventureworks', 'productcategory') }}
    qualify row_number() over (
        partition by "ProductCategoryID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "ProductCategoryID"  as product_category_id,
        "Name"               as product_category_name,
        "ModifiedDate"       as modified_date,
        _loaded_at
    from source
)

select * from renamed