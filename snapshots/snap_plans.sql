{% snapshot snap_plans %}
    {{
        config(
            target_database="saas_analytics",
            target_schema="snapshots",
            unique_key="plan_id",
            strategy="check",
            check_cols=["price_cents", "plan_name", "max_users", "max_storage_gb", "is_active"],
            invalidate_hard_deletes=False,
            tags=["snapshots", "daily"]
        )
    }}

    -- Track pricing and feature changes to plans (SCD Type 2)
    select
        plan_id,
        plan_name,
        price_cents,
        billing_interval,
        features,
        max_users,
        max_storage_gb,
        is_active,
        created_at,
        updated_at
    from {{ source("raw_saas", "plans") }}

{% endsnapshot %}
