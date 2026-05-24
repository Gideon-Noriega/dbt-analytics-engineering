-- Assert that no revenue records have negative amounts
-- This is a critical business rule: refunds are tracked separately
select
    payment_id,
    revenue_amount,
    payment_at
from {{ ref("fct_revenue") }}
where revenue_amount < 0
