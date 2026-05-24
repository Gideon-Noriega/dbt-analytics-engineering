-- Churn Risk Scoring Analysis
-- Identifies users at high risk of churning based on engagement patterns

with user_signals as (
    select
        e.user_id,
        e.email,
        e.company_name,
        e.plan_tier,
        e.engagement_tier,
        e.health_score,
        e.days_since_last_active,
        e.sessions_last_7d,
        e.sessions_last_30d,
        e.weekly_activity_ratio,
        c.lifetime_revenue,
        c.value_segment
    from {{ ref("int_user_engagement") }} e
    left join {{ ref("dim_customer_cohorts") }} c on e.user_id = c.user_id
    where c.subscription_active = true
),

risk_scored as (
    select
        *,
        least(100, greatest(0,
            case
                when days_since_last_active > 14 then 40
                when days_since_last_active > 7 then 25
                when days_since_last_active > 3 then 10
                else 0
            end
            + case
                when weekly_activity_ratio < 0.3 then 30
                when weekly_activity_ratio < 0.5 then 20
                when weekly_activity_ratio < 0.8 then 10
                else 0
            end
            + case
                when sessions_last_30d <= 1 then 30
                when sessions_last_30d <= 4 then 20
                when sessions_last_30d <= 8 then 10
                else 0
            end
        )) as churn_risk_score
    from user_signals
)

select
    *,
    case
        when churn_risk_score >= 70 then 'critical'
        when churn_risk_score >= 50 then 'high'
        when churn_risk_score >= 30 then 'medium'
        else 'low'
    end as risk_category
from risk_scored
where churn_risk_score >= 30
order by churn_risk_score desc
