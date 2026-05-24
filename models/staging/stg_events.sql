{{
    config(
        materialized="incremental",
        unique_key="event_id",
        incremental_strategy="delete+insert",
        tags=["staging", "events", "hourly"],
        pre_hook="{% if is_incremental() %}{{ log_incremental_run(this) }}{% endif %}"
    )
}}

with source as (

    select * from {{ source("raw_saas", "events") }}
    {% if is_incremental() %}
    where received_at > (select coalesce(max(received_at), '1900-01-01') from {{ this }})
    {% endif %}

),

renamed as (

    select
        event_id,
        user_id,
        lower(trim(event_type)) as event_type,
        event_timestamp,
        properties::jsonb as event_properties,

        -- Extract common properties
        (properties::jsonb ->> 'page_url')::varchar(500) as page_url,
        (properties::jsonb ->> 'referrer')::varchar(500) as referrer,
        (properties::jsonb ->> 'device_type')::varchar(50) as device_type,
        (properties::jsonb ->> 'session_id')::varchar(100) as session_id,
        (properties::jsonb ->> 'feature_name')::varchar(100) as feature_name,

        -- Metadata
        received_at,
        current_timestamp as _dbt_loaded_at

    from source

),

validated as (

    select *
    from renamed
    where
        event_id is not null
        and user_id is not null
        and event_timestamp is not null
        and event_timestamp <= current_timestamp  -- No future events

)

select * from validated
