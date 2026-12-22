with source as (
    select * from {{ source('adventureworks', 'productsubcategory') }}
    qualify row_number() over (
        partition by "ProductSubcategoryID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "ProductSubcategoryID"  as product_subcategory_id,
        "ProductCategoryID"     as product_category_id,
        "Name"                  as product_subcategory_name,
        "ModifiedDate"          as modified_date,
        _loaded_at
    from source
)

select * from renamed