{% test not_null_where(model, column_name, where) %}
    select {{ column_name }}
    from {{ model }}
    where {{ where }}
      and {{ column_name }} is null
{% endtest %}
