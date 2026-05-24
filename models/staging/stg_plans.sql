{{
    config(
        materialized="table",
        tags=["staging", "plans", "daily"]
    )
}}

with source as (

    select * from {{ source("raw_saas", "plans") }}

),

renamed as (

    select
        plan_id,
        plan_name,
        (price_cents / 100.0)::numeric(10, 2) as monthly_price,
        price_cents as monthly_price_cents,

        case billing_interval
            when 'annual' then (price_cents / 100.0 * 12)::numeric(10, 2)
            else (price_cents / 100.0)::numeric(10, 2)
        end as annual_price,

        billing_interval,
        features::jsonb as features_json,

        -- Plan tier classification
        case
            when price_cents = 0 then 'free'
            when price_cents <= 2900 then 'starter'
            when price_cents <= 9900 then 'professional'
            else 'enterprise'
        end as plan_tier,

        max_users,
        max_storage_gb,
        is_active,
        created_at,
        updated_at,

        current_timestamp as _dbt_loaded_at

    from source

)

select * from renamed
