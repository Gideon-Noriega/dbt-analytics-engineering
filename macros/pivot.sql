{% macro pivot(column, values, alias=True, agg="sum", cmp="=", then_value=1, else_value=0, prefix="", suffix="") %}
    {%- for value in values %}
        {{ agg }}(
            case
                when {{ column }} {{ cmp }} '{{ value }}'
                then {{ then_value }}
                else {{ else_value }}
            end
        )
        {% if alias %}
            as {{ prefix }}{{ value | replace(" ", "_") | replace("-", "_") | lower }}{{ suffix }}
        {% endif %}
        {% if not loop.last %},{% endif %}
    {%- endfor %}
{%- endmacro %}
