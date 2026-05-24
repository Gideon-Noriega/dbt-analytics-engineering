{{
    config(
        materialized="table",
        tags=["marts", "marketing", "daily"]
    )
}}

-- Cohort retention matrix: shows retention rates by signup month

with user_activity as (

    select
        user_id,
        date_trunc('month', session_start)::date as activity_month
    from {{ ref("int_user_sessions") }}
    group by 1, 2

),

users as (

    select
        user_id,
        signup_month::date as cohort_month
    from {{ ref("stg_users") }}

),

cohort_size as (

    select
        cohort_month,
        count(distinct user_id) as cohort_users
    from users
    group by 1

),

retention_data as (

    select
        u.cohort_month,
        a.activity_month,
        (extract(year from age(a.activity_month, u.cohort_month)) * 12 +
         extract(month from age(a.activity_month, u.cohort_month)))::int as months_since_signup,
        count(distinct u.user_id) as active_users

    from users u
    inner join user_activity a on u.user_id = a.user_id
    where a.activity_month >= u.cohort_month
    group by 1, 2, 3

),

final as (

    select
        r.cohort_month,
        r.activity_month,
        r.months_since_signup,
        cs.cohort_users,
        r.active_users,
        (r.active_users::float / cs.cohort_users * 100)::numeric(5, 2) as retention_rate_pct,

        -- Benchmark flags
        case
            when r.months_since_signup = 1 and (r.active_users::float / cs.cohort_users) >= 0.7 then true
            when r.months_since_signup = 3 and (r.active_users::float / cs.cohort_users) >= 0.5 then true
            when r.months_since_signup = 6 and (r.active_users::float / cs.cohort_users) >= 0.3 then true
            when r.months_since_signup = 12 and (r.active_users::float / cs.cohort_users) >= 0.2 then true
            else false
        end as meets_retention_benchmark

    from retention_data r
    inner join cohort_size cs on r.cohort_month = cs.cohort_month
    order by r.cohort_month, r.months_since_signup

)

select * from final
