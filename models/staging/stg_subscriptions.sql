{{
    config(
        materialized="incremental",
        unique_key="subscription_id",
        incremental_strategy="merge",
        merge_update_columns=["status", "canceled_at", "current_period_start", "current_period_end", "updated_at", "_dbt_loaded_at"],
        tags=["staging", "subscriptions", "daily"]
    )
}}

with source as (

    select * from {{ source("raw_saas", "subscriptions") }}
    {% if is_incremental() %}
    where updated_at > (select coalesce(max(updated_at), '1900-01-01') from {{ this }})
    {% endif %}

),

renamed as (

    select
        subscription_id,
        user_id,
        plan_id,

        -- Standardize status values
        case lower(trim(status))
            when 'active' then 'active'
            when 'trialing' then 'trialing'
            when 'past_due' then 'past_due'
            when 'canceled' then 'canceled'
            when 'cancelled' then 'canceled'
            when 'unpaid' then 'unpaid'
            else 'unknown'
        end as status,

        started_at,
        canceled_at,
        current_period_start,
        current_period_end,
        trial_start,
        trial_end,
        created_at,
        updated_at,

        -- Derived
        case
            when canceled_at is not null then canceled_at::date - started_at::date
            else current_date - started_at::date
        end as subscription_duration_days,

        case
            when status in ('active', 'trialing') then true
            else false
        end as is_active,

        current_timestamp as _dbt_loaded_at

    from source
    where subscription_id is not null

)

select * from renamed
