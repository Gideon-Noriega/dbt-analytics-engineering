{{
    config(
        materialized="table",
        tags=["intermediate", "revenue", "daily"]
    )
}}

with payments as (

    select * from {{ ref("stg_payments") }}
    where payment_status = 'succeeded'

),

subscriptions as (

    select * from {{ ref("stg_subscriptions") }}

),

plans as (

    select * from {{ ref("stg_plans") }}

),

-- Generate date spine for MRR calculation
date_spine as (

    {{ date_spine(
        datepart="month",
        start_date="cast( ~ var(start_date) ~  as date)",
        end_date="current_date"
    ) }}

),

-- Calculate MRR for each month
monthly_revenue as (

    select
        d.date_month,
        s.user_id,
        s.subscription_id,
        s.plan_id,
        p.plan_name,
        p.plan_tier,
        p.monthly_price as mrr,

        -- Revenue classification
        case
            when s.started_at >= d.date_month
                and s.started_at < d.date_month + interval '1 month'
            then 'new'
            when s.canceled_at >= d.date_month
                and s.canceled_at < d.date_month + interval '1 month'
            then 'churned'
            else 'existing'
        end as revenue_type

    from date_spine d
    inner join subscriptions s
        on s.started_at < d.date_month + interval '1 month'
        and (s.canceled_at is null or s.canceled_at >= d.date_month)
    inner join plans p on s.plan_id = p.plan_id

),

aggregated as (

    select
        date_month,
        count(distinct user_id) as active_subscribers,
        count(distinct subscription_id) as active_subscriptions,
        sum(mrr) as total_mrr,
        sum(case when revenue_type = 'new' then mrr else 0 end) as new_mrr,
        sum(case when revenue_type = 'churned' then mrr else 0 end) as churned_mrr,
        sum(case when revenue_type = 'existing' then mrr else 0 end) as existing_mrr,

        -- Plan tier breakdown
        sum(case when plan_tier = 'enterprise' then mrr else 0 end) as enterprise_mrr,
        sum(case when plan_tier = 'professional' then mrr else 0 end) as professional_mrr,
        sum(case when plan_tier = 'starter' then mrr else 0 end) as starter_mrr,

        -- ARR
        sum(mrr) * 12 as total_arr

    from monthly_revenue
    group by 1

)

select
    *,
    -- Month-over-month growth
    total_mrr - lag(total_mrr) over (order by date_month) as mrr_change,
    (total_mrr - lag(total_mrr) over (order by date_month))::float /
        nullif(lag(total_mrr) over (order by date_month), 0) * 100
        as mrr_growth_pct,

    -- Net revenue retention
    (total_mrr - new_mrr)::float /
        nullif(lag(total_mrr) over (order by date_month), 0) * 100
        as net_revenue_retention_pct

from aggregated
order by date_month
