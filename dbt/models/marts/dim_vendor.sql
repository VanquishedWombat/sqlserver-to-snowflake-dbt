select
    vendor_id,
    account_number,
    vendor_name,
    credit_rating,
    is_preferred_vendor,
    is_active
from {{ ref('stg_adventureworks__vendor') }}