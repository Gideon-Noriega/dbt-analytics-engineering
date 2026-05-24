-- Assert MRR does not have gaps (missing months) in the time series
with months as (
    select
        date_month,
        lead(date_month) over (order by date_month) as next_month
    from {{ ref("fct_mrr") }}
)
select
    date_month,
    next_month,
    next_month - date_month as gap_days
from months
where next_month is not null
  and (next_month - date_month) > 32
