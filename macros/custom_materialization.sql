{% materialization rolling_window, adapter="postgres" %}

    {%- set target_relation = this -%}
    {%- set existing_relation = load_relation(this) -%}
    {%- set tmp_relation = make_temp_relation(this) -%}
    {%- set window_size = config.get("window_size", 30) -%}
    {%- set partition_by = config.get("partition_by", []) -%}

    {{ run_hooks(pre_hooks) }}

    {% call statement("main") %}
        create temporary table {{ tmp_relation }} as (
            {{ sql }}
        );
    {% endcall %}

    {% if existing_relation is not none %}
        {% call statement("drop_existing") %}
            drop table if exists {{ target_relation }} cascade;
        {% endcall %}
    {% endif %}

    {% call statement("rename") %}
        create table {{ target_relation }} as (
            select * from {{ tmp_relation }}
        );
    {% endcall %}

    {% call statement("cleanup") %}
        drop table if exists {{ tmp_relation }};
    {% endcall %}

    {% if partition_by %}
        {% call statement("create_index") %}
            create index if not exists idx_{{ target_relation.identifier }}_partition
            on {{ target_relation }} ({{ partition_by | join(", ") }});
        {% endcall %}
    {% endif %}

    {{ run_hooks(post_hooks) }}

    {{ return({"relations": [target_relation]}) }}

{% endmaterialization %}
