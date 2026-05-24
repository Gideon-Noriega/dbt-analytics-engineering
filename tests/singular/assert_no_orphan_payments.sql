-- Assert all payments reference valid subscriptions
select
    p.payment_id,
    p.subscription_id,
    p.amount,
    p.payment_at
from {{ ref("stg_payments") }} p
left join {{ ref("stg_subscriptions") }} s
    on p.subscription_id = s.subscription_id
where s.subscription_id is null
  and p.subscription_id is not null
