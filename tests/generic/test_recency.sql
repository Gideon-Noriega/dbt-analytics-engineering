{% test recency(model, field, datepart, interval) %}
    select
        max({{ field }}) as most_recent,
        current_timestamp as check_time
    from {{ model }}
    having max({{ field }}) < current_timestamp - interval '{{ interval }} {{ datepart }}'
{% endtest %}
