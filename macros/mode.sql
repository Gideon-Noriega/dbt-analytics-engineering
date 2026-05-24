{% macro mode(column) %}
    (
        select {{ column }}
        from (
            select {{ column }}, count(*) as cnt
            from source
            where {{ column }} is not null
            group by {{ column }}
            order by cnt desc
            limit 1
        ) as mode_subquery
    )
{% endmacro %}
