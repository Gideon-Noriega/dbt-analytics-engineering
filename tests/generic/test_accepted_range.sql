{% test accepted_range(model, column_name, min_value=None, max_value=None, inclusive=True) %}
    select {{ column_name }}
    from {{ model }}
    where
        {% if min_value is not none %}
            {{ column_name }} {% if inclusive %}<{% else %}<={% endif %} {{ min_value }}
        {% endif %}
        {% if min_value is not none and max_value is not none %}
            or
        {% endif %}
        {% if max_value is not none %}
            {{ column_name }} {% if inclusive %}>{% else %}>={% endif %} {{ max_value }}
        {% endif %}
{% endtest %}
