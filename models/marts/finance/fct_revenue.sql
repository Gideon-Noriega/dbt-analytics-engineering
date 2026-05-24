{{
    config(
        materialized="incremental",
        unique_key="revenue_id",
        incremental_strategy="merge",
        tags=["marts", "finance", "daily", "critical"],
        contract={"enforced": true},
        access="public",
        post_hook=[
            "analyze {{ this }}",
            "{{ grant_select(this, \"finance_team\") }}"
        ]
    )
}}

with payments as (

    select * from {{ ref("stg_payments") }}
    where payment_status = 'succeeded'
    {% if is_incremental() %}
    and payment_at > (select coalesce(max(payment_at), '1900-01-01') from {{ this }})
    {% endif %}

),

subscriptions as (

    select * from {{ ref("stg_subscriptions") }}

),

plans as (

    select * from {{ ref("stg_plans") }}

),

users as (

    select * from {{ ref("stg_users") }}

),

revenue_facts as (

    select
        {{ generate_surrogate_key(["p.payment_id", "p.payment_at"]) }} as revenue_id,
        p.payment_id,
        p.subscription_id,
        p.user_id,
        u.company_name,
        u.plan_tier as user_plan_tier,
        s.plan_id,
        pl.plan_name,
        pl.plan_tier,
        pl.billing_interval,

        -- Revenue metrics
        p.amount as revenue_amount,
        p.currency,
        p.payment_method,
        p.payment_at,
        p.payment_month,
        p.payment_quarter,

        -- Subscription context
        s.started_at as subscription_started_at,
        s.subscription_duration_days,
        case
            when s.subscription_duration_days <= 30 then '0-30d'
            when s.subscription_duration_days <= 90 then '31-90d'
            when s.subscription_duration_days <= 180 then '91-180d'
            when s.subscription_duration_days <= 365 then '181-365d'
            else '365d+'
        end as customer_tenure_bucket,

        -- Time dimensions
        extract(year from p.payment_at) as payment_year,
        extract(month from p.payment_at) as payment_month_num,
        extract(dow from p.payment_at) as payment_day_of_week,

        current_timestamp as _dbt_loaded_at

    from payments p
    left join subscriptions s on p.subscription_id = s.subscription_id
    left join plans pl on s.plan_id = pl.plan_id
    left join users u on p.user_id = u.user_id

)

select * from revenue_facts
