{{
    config(
        materialized="incremental",
        unique_key="session_id",
        incremental_strategy="merge",
        cluster_by=["user_id", "session_start"],
        tags=["intermediate", "sessions", "hourly"]
    )
}}

with events as (

    select * from {{ ref("stg_events") }}
    {% if is_incremental() %}
    where event_timestamp > (select coalesce(max(session_end), '1900-01-01') - interval '2 hours' from {{ this }})
    {% endif %}

),

-- Sessionization: group events within 30-minute inactivity windows
session_boundaries as (

    select
        *,
        case
            when event_timestamp - lag(event_timestamp) over (
                partition by user_id order by event_timestamp
            ) > interval '30 minutes'
            then 1
            else 0
        end as is_new_session
    from events

),

session_ids as (

    select
        *,
        coalesce(
            session_id,
            {{ generate_surrogate_key(["user_id", "sum(is_new_session) over (partition by user_id order by event_timestamp)"]) }}
        ) as computed_session_id
    from session_boundaries

),

sessionized as (

    select
        computed_session_id as session_id,
        user_id,
        min(event_timestamp) as session_start,
        max(event_timestamp) as session_end,
        count(*) as event_count,
        count(distinct event_type) as distinct_event_types,

        -- Session metrics
        extract(epoch from max(event_timestamp) - min(event_timestamp)) / 60.0 as session_duration_minutes,

        -- Feature engagement
        count(case when event_type = 'feature_use' then 1 end) as feature_interactions,
        count(case when event_type = 'page_view' then 1 end) as page_views,
        count(case when event_type = 'error' then 1 end) as error_count,

        -- Device and context
        {{ mode("device_type") }} as primary_device,
        min(page_url) as landing_page,
        min(referrer) as entry_referrer

    from session_ids
    group by 1, 2

)

select * from sessionized
where session_duration_minutes >= 0  -- Filter out impossible sessions
