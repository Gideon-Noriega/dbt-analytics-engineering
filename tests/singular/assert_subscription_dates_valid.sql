-- Assert that subscription start dates are always before end/cancel dates
select
    subscription_id,
    started_at,
    canceled_at,
    current_period_start,
    current_period_end
from {{ ref("stg_subscriptions") }}
where
    (canceled_at is not null and canceled_at < started_at)
    or (current_period_end < current_period_start)
