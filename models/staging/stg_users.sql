{{
    config(
        materialized="view",
        tags=["staging", "users", "daily"]
    )
}}

with source as (

    select * from {{ source("raw_saas", "users") }}

),

renamed as (

    select
        user_id,
        lower(trim(email)) as email,
        split_part(email, '@', 2) as email_domain,
        coalesce(company_name, 'Unknown') as company_name,
        coalesce(company_size, 'unknown') as company_size,

        -- Standardize plan tier
        case
            when lower(plan_tier) in ('enterprise', 'ent') then 'enterprise'
            when lower(plan_tier) in ('professional', 'pro') then 'professional'
            when lower(plan_tier) in ('starter', 'basic') then 'starter'
            when lower(plan_tier) in ('free', 'trial') then 'free'
            else 'unknown'
        end as plan_tier,

        country_code,
        timezone,
        created_at,
        updated_at,
        is_active,

        -- Derived fields
        date_trunc('month', created_at) as signup_month,
        current_date - created_at::date as account_age_days,

        current_timestamp as _dbt_loaded_at

    from source
    where user_id is not null

)

select * from renamed
