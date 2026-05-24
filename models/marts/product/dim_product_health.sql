{{
    config(
        materialized="table",
        tags=["marts", "product", "daily"]
    )
}}

-- Product health dashboard: aggregated feature and engagement metrics

with feature_usage as (

    select
        feature_name,
        usage_date,
        count(distinct user_id) as daily_active_users,
        sum(usage_count) as total_interactions,
        avg(error_rate_pct)::numeric(5, 2) as avg_error_rate,
        count(case when is_power_usage_day then 1 end) as power_usage_days
    from {{ ref("fct_feature_usage") }}
    group by 1, 2

),

feature_summary as (

    select
        feature_name,

        -- Current metrics (last 7 days)
        avg(case when usage_date >= current_date - 7 then daily_active_users end)::int as dau_7d_avg,
        sum(case when usage_date >= current_date - 7 then total_interactions else 0 end) as interactions_7d,
        avg(case when usage_date >= current_date - 7 then avg_error_rate end)::numeric(5, 2) as error_rate_7d,

        -- Trend (compare last 7d vs prior 7d)
        avg(case when usage_date >= current_date - 7 then daily_active_users end)::float /
            nullif(avg(case when usage_date between current_date - 14 and current_date - 8 then daily_active_users end), 0)
            as dau_wow_ratio,

        -- Lifetime
        count(distinct usage_date) as total_active_days,
        min(usage_date) as feature_first_used,
        max(usage_date) as feature_last_used,
        sum(total_interactions) as lifetime_interactions

    from feature_usage
    group by 1

),

final as (

    select
        *,
        -- Feature health classification
        case
            when dau_7d_avg >= 100 and error_rate_7d < 1 then 'healthy'
            when dau_7d_avg >= 50 and error_rate_7d < 5 then 'stable'
            when error_rate_7d >= 10 then 'degraded'
            when dau_7d_avg < 10 then 'low_adoption'
            else 'needs_attention'
        end as feature_health_status,

        -- Growth classification
        case
            when dau_wow_ratio > 1.2 then 'growing'
            when dau_wow_ratio between 0.8 and 1.2 then 'stable'
            when dau_wow_ratio < 0.8 then 'declining'
            else 'new'
        end as growth_trend

    from feature_summary

)

select * from final
order by dau_7d_avg desc nulls last
