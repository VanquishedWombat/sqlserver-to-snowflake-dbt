{% macro to_gbp(usd_amount, usd_to_gbp_rate) %}
    round({{ usd_amount }} * {{ usd_to_gbp_rate }}, 4)
{% endmacro %}