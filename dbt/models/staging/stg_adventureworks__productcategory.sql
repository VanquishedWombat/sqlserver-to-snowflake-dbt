with source as (
    select * from {{ source('adventureworks', 'productcategory') }}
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