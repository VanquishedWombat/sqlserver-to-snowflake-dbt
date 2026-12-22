with source as (
    select * from {{ source('adventureworks', 'product') }}
    qualify row_number() over (
        partition by "ProductID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
),

renamed as (
    select
        "ProductID"              as product_id,
        "Name"                   as product_name,
        "ProductNumber"          as product_number,
        "MakeFlag"               as is_made_in_house,
        "FinishedGoodsFlag"      as is_finished_good,
        "Color"                  as color,
        "SafetyStockLevel"       as safety_stock_level,
        "ReorderPoint"           as reorder_point,
        "StandardCost"           as standard_cost_usd,
        "ListPrice"              as list_price_usd,
        "Size"                   as size,
        "SizeUnitMeasureCode"    as size_unit_measure_code,
        "WeightUnitMeasureCode"  as weight_unit_measure_code,
        "Weight"                 as weight,
        "DaysToManufacture"      as days_to_manufacture,
        "ProductLine"            as product_line,
        "Class"                  as product_class,
        "Style"                  as product_style,
        "ProductSubcategoryID"   as product_subcategory_id,
        "ProductModelID"         as product_model_id,
        "SellStartDate"          as sell_start_date,
        "SellEndDate"            as sell_end_date,
        "DiscontinuedDate"       as discontinued_date,
        "ModifiedDate"           as modified_date,
        _loaded_at
    from source
)

select * from renamed