select
    product_id,
    standard_cost_usd,
    dbt_valid_from,
    dbt_valid_to
from {{ ref('snap_product_cost') }}
where product_id in (707, 708, 711, 712, 713)
order by product_id, dbt_valid_from