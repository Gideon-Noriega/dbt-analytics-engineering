{{
    config(
        materialized="incremental",
        unique_key="payment_id",
        incremental_strategy="delete+insert",
        tags=["staging", "payments", "daily"]
    )
}}

with source as (

    select * from {{ source("raw_saas", "payments") }}
    {% if is_incremental() %}
    where created_at > (select coalesce(max(created_at), '1900-01-01') from {{ this }})
    {% endif %}

),

renamed as (

    select
        payment_id,
        subscription_id,
        user_id,

        -- Convert cents to dollars
        amount_cents,
        (amount_cents / 100.0)::numeric(10, 2) as amount,
        upper(coalesce(currency, 'USD')) as currency,

        -- Standardize status
        case lower(trim(status))
            when 'succeeded' then 'succeeded'
            when 'success' then 'succeeded'
            when 'failed' then 'failed'
            when 'failure' then 'failed'
            when 'refunded' then 'refunded'
            when 'pending' then 'pending'
            else 'unknown'
        end as payment_status,

        payment_method,
        failure_reason,
        refund_reason,
        created_at as payment_at,

        -- Derived
        date_trunc('month', created_at) as payment_month,
        date_trunc('quarter', created_at) as payment_quarter,

        current_timestamp as _dbt_loaded_at

    from source
    where payment_id is not null

)

select * from renamed
