select
    currency_rate_date,
    average_rate as usd_to_gbp_rate
from {{ ref('stg_adventureworks__currencyrate') }}
where from_currency_code = 'USD'
  and to_currency_code   = 'GBP'