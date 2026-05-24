{{
    config(
        materialized="table",
        tags=["intermediate", "engagement", "daily"]
    )
}}

with sessions as (

    select * from {{ ref("int_user_sessions") }}

),

users as (

    select * from {{ ref("stg_users") }}

),

subscriptions as (

    select * from {{ ref("stg_subscriptions") }}
    where is_active = true

),

-- Aggregate user engagement over rolling windows
user_engagement as (

    select
        s.user_id,
        u.email,
        u.plan_tier,
        u.company_name,
        u.signup_month,
        u.account_age_days,

        -- Lifetime metrics
        count(distinct s.session_id) as total_sessions,
        sum(s.event_count) as total_events,
        sum(s.feature_interactions) as total_feature_interactions,
        avg(s.session_duration_minutes)::numeric(10, 2) as avg_session_duration_minutes,

        -- Last 7 days
        count(distinct case when s.session_start >= current_date - interval '7 days' then s.session_id end) as sessions_last_7d,
        sum(case when s.session_start >= current_date - interval '7 days' then s.event_count else 0 end) as events_last_7d,

        -- Last 30 days
        count(distinct case when s.session_start >= current_date - interval '30 days' then s.session_id end) as sessions_last_30d,
        sum(case when s.session_start >= current_date - interval '30 days' then s.event_count else 0 end) as events_last_30d,

        -- Engagement scoring
        max(s.session_start) as last_active_at,
        current_date - max(s.session_start)::date as days_since_last_active,

        -- Activity trend (compare last 7d vs prior 7d)
        count(distinct case when s.session_start >= current_date - interval '7 days' then s.session_id end)::float /
            nullif(count(distinct case when s.session_start between current_date - interval '14 days' and current_date - interval '7 days' then s.session_id end), 0)
            as weekly_activity_ratio

    from sessions s
    inner join users u on s.user_id = u.user_id
    group by 1, 2, 3, 4, 5, 6

),

engagement_scored as (

    select
        *,
        -- Engagement tier based on composite score
        case
            when days_since_last_active > {{ var("churn_threshold_days", 30) }} then 'churned'
            when sessions_last_7d >= 5 and avg_session_duration_minutes >= 10 then 'power_user'
            when sessions_last_7d >= 3 then 'active'
            when sessions_last_30d >= 4 then 'regular'
            when sessions_last_30d >= 1 then 'occasional'
            else 'dormant'
        end as engagement_tier,

        -- Health score (0-100)
        least(100, greatest(0,
            (sessions_last_7d * 10) +
            (least(avg_session_duration_minutes, 30) * 2) +
            (case when days_since_last_active <= 1 then 20 when days_since_last_active <= 3 then 10 else 0 end)
        ))::int as health_score

    from user_engagement

)

select * from engagement_scored
