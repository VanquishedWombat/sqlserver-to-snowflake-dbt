with source as (
    select * from {{ source('adventureworks', 'currencyrate') }}
),

renamed as (
    select
        "CurrencyRateID"    as currency_rate_id,
        "CurrencyRateDate"  as currency_rate_date,
        "FromCurrencyCode"  as from_currency_code,
        "ToCurrencyCode"    as to_currency_code,
        "AverageRate"       as average_rate,
        "EndOfDayRate"      as end_of_day_rate,
        "ModifiedDate"      as modified_date,
        _loaded_at
    from source
)

select * from renamed