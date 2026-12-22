with source as (
    select * from {{ source('adventureworks', 'currencyrate') }}
    qualify row_number() over (
        partition by "CurrencyRateID"
        order by _loaded_at desc, "ModifiedDate" desc
    ) = 1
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