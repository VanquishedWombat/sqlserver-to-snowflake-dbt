select
    p.product_id,
    p.product_number,
    p.product_name,
    s.product_subcategory_name,
    c.product_category_name,
    p.color,
    p.is_finished_good,
    p.standard_cost_usd,
    p.list_price_usd,
    p.sell_start_date,
    p.sell_end_date
from {{ ref('stg_adventureworks__product') }} as p
left join {{ ref('stg_adventureworks__productsubcategory') }} as s
    on s.product_subcategory_id = p.product_subcategory_id
left join {{ ref('stg_adventureworks__productcategory') }} as c
    on c.product_category_id = s.product_category_id