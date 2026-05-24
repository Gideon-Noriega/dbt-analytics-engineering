{{
    config(
        materialized="table",
        tags=["marts", "finance", "daily", "critical"],
        contract={"enforced": true},
        access="public"
    )
}}

-- Monthly Recurring Revenue fact table
-- Provides a complete view of MRR movements for financial reporting

with revenue_periods as (

    select * from {{ ref("int_revenue_by_period") }}

),

final as (

    select
        date_month,
        active_subscribers,
        active_subscriptions,
        total_mrr,
        total_arr,
        new_mrr,
        churned_mrr,
        existing_mrr,
        enterprise_mrr,
        professional_mrr,
        starter_mrr,
        mrr_change,
        mrr_growth_pct,
        net_revenue_retention_pct,

        -- Cumulative metrics
        sum(total_mrr) over (order by date_month) as cumulative_revenue,

        -- Moving averages
        avg(total_mrr) over (
            order by date_month
            rows between 2 preceding and current row
        )::numeric(12, 2) as mrr_3mo_avg,

        -- Churn rate
        case
            when lag(active_subscribers) over (order by date_month) > 0
            then (lag(active_subscribers) over (order by date_month) - active_subscribers + 
                  count(*) over (order by date_month rows between current row and current row))::float /
                 lag(active_subscribers) over (order by date_month) * 100
            else 0
        end as gross_churn_rate_pct,

        current_timestamp as _dbt_loaded_at

    from revenue_periods

)

select * from final
order by date_month
