{% docs __overview__ %}
# SaaS Analytics Engineering Platform

This project transforms raw product events, subscription data, and payment
information into business-ready analytics marts.

## Data Flow
1. Sources - Raw data from Segment, Stripe, and application database
2. Staging - Clean, rename, and validate source data
3. Intermediate - Sessionization, engagement scoring, revenue calculations
4. Marts - Final tables by domain (Finance, Marketing, Product)

## Key Marts
| Mart | Description |
|------|-------------|
| fct_revenue | Every successful payment with full context |
| fct_mrr | Monthly recurring revenue trends |
| dim_customer_cohorts | Customer lifecycle and value segmentation |
| fct_feature_usage | Daily feature usage metrics |
| dim_product_health | Feature health and adoption status |

{% enddocs %}
