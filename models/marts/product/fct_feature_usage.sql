{{
    config(
        materialized="incremental",
        unique_key=["user_id", "feature_name", "usage_date"],
        incremental_strategy="merge",
        tags=["marts", "product", "hourly"],
        post_hook="analyze {{ this }}"
    )
}}

-- Feature usage fact table for product analytics

with events as (

    select * from {{ ref("stg_events") }}
    where event_type = 'feature_use'
    and feature_name is not null
    {% if is_incremental() %}
    and event_timestamp > (select coalesce(max(usage_date), '1900-01-01')::timestamp from {{ this }})
    {% endif %}

),

users as (

    select user_id, plan_tier, company_name, company_size
    from {{ ref("stg_users") }}

),

daily_feature_usage as (

    select
        e.user_id,
        e.feature_name,
        e.event_timestamp::date as usage_date,
        u.plan_tier,
        u.company_name,
        u.company_size,

        -- Usage metrics
        count(*) as usage_count,
        count(distinct e.session_id) as sessions_with_feature,
        min(e.event_timestamp) as first_use_of_day,
        max(e.event_timestamp) as last_use_of_day,

        -- Error tracking
        count(case when e.event_properties ->> 'success' = 'false' then 1 end) as error_count,

        current_timestamp as _dbt_loaded_at

    from events e
    inner join users u on e.user_id = u.user_id
    group by 1, 2, 3, 4, 5, 6

),

enriched as (

    select
        *,
        -- Feature adoption tracking
        row_number() over (
            partition by user_id, feature_name
            order by usage_date
        ) as day_number_using_feature,

        -- Power user flag for this feature
        case
            when usage_count >= 10 then true
            else false
        end as is_power_usage_day,

        -- Error rate
        case
            when usage_count > 0
            then (error_count::float / usage_count * 100)::numeric(5, 2)
            else 0
        end as error_rate_pct

    from daily_feature_usage

)

select * from enriched
