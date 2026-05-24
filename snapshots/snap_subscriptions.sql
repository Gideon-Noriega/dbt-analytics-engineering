{% snapshot snap_subscriptions %}
    {{
        config(
            target_database="saas_analytics",
            target_schema="snapshots",
            unique_key="subscription_id",
            strategy="timestamp",
            updated_at="updated_at",
            invalidate_hard_deletes=True,
            tags=["snapshots", "daily"]
        )
    }}

    -- Track all changes to subscription records (SCD Type 2)
    select
        subscription_id,
        user_id,
        plan_id,
        status,
        started_at,
        canceled_at,
        current_period_start,
        current_period_end,
        trial_start,
        trial_end,
        updated_at
    from {{ source("raw_saas", "subscriptions") }}

{% endsnapshot %}
