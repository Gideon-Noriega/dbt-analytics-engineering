{% macro log_run_start() %}
    {%- if execute -%}
        {{ log("dbt run started at " ~ run_started_at ~ " targeting " ~ target.name, info=True) }}
    {%- endif -%}
{% endmacro %}

{% macro log_run_end() %}
    {%- if execute -%}
        {{ log("dbt run completed. Results: " ~ results | length ~ " models processed.", info=True) }}
    {%- endif -%}
{% endmacro %}

{% macro log_incremental_run(model) %}
    {%- if execute -%}
        {{ log("Incremental run for " ~ model ~ " at " ~ run_started_at, info=True) }}
    {%- endif -%}
{% endmacro %}

{% macro grant_select_on_schemas(schemas) %}
    {%- if target.name == "prod" -%}
        {%- for schema in schemas -%}
            grant usage on schema {{ schema }} to role analytics_reader;
            grant select on all tables in schema {{ schema }} to role analytics_reader;
        {%- endfor -%}
    {%- endif -%}
{% endmacro %}

{% macro grant_select(model, role) %}
    {%- if target.name == "prod" -%}
        grant select on {{ model }} to {{ role }};
    {%- endif -%}
{% endmacro %}
