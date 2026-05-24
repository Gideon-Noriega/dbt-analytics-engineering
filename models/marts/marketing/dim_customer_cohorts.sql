{{
    config(
        materialized="table",
        tags=["marts", "marketing", "daily"],
        access="public"
    )
}}

-- Customer cohort analysis for marketing attribution and retention

with users as (

    select * from {{ ref("stg_users") }}

),

subscriptions as (

    select * from {{ ref("stg_subscriptions") }}

),

engagement as (

    select * from {{ ref("int_user_engagement") }}

),

payments as (

    select
        user_id,
        sum(amount) as lifetime_revenue,
        count(*) as total_payments,
        min(payment_at) as first_payment_at,
        max(payment_at) as last_payment_at
    from {{ ref("stg_payments") }}
    where payment_status = 'succeeded'
    group by 1

),

cohort_base as (

    select
        u.user_id,
        u.email,
        u.company_name,
        u.company_size,
        u.plan_tier,
        u.country_code,
        u.signup_month as cohort_month,
        u.created_at as signup_date,
        u.account_age_days,

        -- Subscription info
        s.subscription_id,
        s.status as subscription_status,
        s.started_at as subscription_start,
        s.canceled_at as subscription_canceled,
        s.is_active as subscription_active,

        -- Revenue
        coalesce(p.lifetime_revenue, 0) as lifetime_revenue,
        coalesce(p.total_payments, 0) as total_payments,
        p.first_payment_at,
        p.last_payment_at,

        -- Engagement
        coalesce(e.total_sessions, 0) as total_sessions,
        coalesce(e.sessions_last_30d, 0) as sessions_last_30d,
        e.engagement_tier,
        coalesce(e.health_score, 0) as health_score,
        e.last_active_at,
        coalesce(e.days_since_last_active, 999) as days_since_last_active

    from users u
    left join subscriptions s on u.user_id = s.user_id
    left join payments p on u.user_id = p.user_id
    left join engagement e on u.user_id = e.user_id

),

final as (

    select
        *,
        -- Customer lifecycle stage
        case
            when subscription_active and lifetime_revenue > 0 then 'active_paying'
            when subscription_active and lifetime_revenue = 0 then 'active_free'
            when subscription_canceled is not null then 'churned'
            when days_since_last_active > {{ var("churn_threshold_days") }} then 'at_risk'
            when total_sessions = 0 then 'never_activated'
            else 'prospect'
        end as lifecycle_stage,

        -- Customer value segment
        case
            when lifetime_revenue >= 10000 then 'whale'
            when lifetime_revenue >= 1000 then 'high_value'
            when lifetime_revenue >= 100 then 'mid_value'
            when lifetime_revenue > 0 then 'low_value'
            else 'non_paying'
        end as value_segment,

        -- Months since signup
        extract(year from age(current_date, signup_date)) * 12 +
            extract(month from age(current_date, signup_date)) as months_since_signup

    from cohort_base

)

select * from final
