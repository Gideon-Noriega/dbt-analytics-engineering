{% macro date_spine(datepart, start_date, end_date) %}
    {{ return(adapter.dispatch("date_spine", "saas_analytics")(datepart, start_date, end_date)) }}
{% endmacro %}

{% macro default__date_spine(datepart, start_date, end_date) %}

with rawdata as (
    select
        generate_series(
            {{ start_date }},
            {{ end_date }},
            '1 {{ datepart }}'::interval
        )::date as date_{{ datepart }}
)

select * from rawdata

{% endmacro %}
