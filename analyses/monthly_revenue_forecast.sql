-- Monthly Revenue Forecast Analysis
-- Uses linear regression on historical MRR to project future revenue

with historical as (
    select
        date_month,
        total_mrr,
        row_number() over (order by date_month) as month_number
    from {{ ref("fct_mrr") }}
    where date_month >= current_date - interval '12 months'
),

regression as (
    select
        count(*) as n,
        sum(month_number) as sum_x,
        sum(total_mrr) as sum_y,
        sum(month_number * total_mrr) as sum_xy,
        sum(month_number * month_number) as sum_x2
    from historical
),

coefficients as (
    select
        (n * sum_xy - sum_x * sum_y) / nullif(n * sum_x2 - sum_x * sum_x, 0) as slope,
        (sum_y - ((n * sum_xy - sum_x * sum_y) / nullif(n * sum_x2 - sum_x * sum_x, 0)) * sum_x) / n as intercept
    from regression
),

forecast as (
    select
        h.date_month,
        h.total_mrr as actual_mrr,
        (c.slope * h.month_number + c.intercept)::numeric(12, 2) as predicted_mrr,
        (c.slope * (h.month_number + 1) + c.intercept)::numeric(12, 2) as next_month_forecast,
        (c.slope * (h.month_number + 3) + c.intercept)::numeric(12, 2) as three_month_forecast
    from historical h
    cross join coefficients c
)

select * from forecast
order by date_month
