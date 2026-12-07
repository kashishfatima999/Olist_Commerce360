# Analytical SQL Queries (`05_Analytics/analytical_sql/`)

Owner: Member 2 (Aliyah Rasheed, 24L-2544)

## Contents
- `01_analytical_queries.sql`: Answers business questions `BQ-01` through `BQ-13` using `project_dw` fact/dimension tables and `project_reporting` views.

## Question Mapping
| Query | Business Question | Primary Source Tables / Views |
|---|---|---|
| `BQ-01` | Monthly item sales revenue, orders, AOV, MoM growth | `project_reporting.vw_monthly_sales` |
| `BQ-02` | Category revenue, units sold, share of total | `project_reporting.vw_product_performance` |
| `BQ-03` | Regional and state revenue, orders, AOV | `fact_orders`, `dim_customer`, `dim_order_status` |
| `BQ-04` | Seller concentration (top 10% share) and state distribution | `fact_order_items`, `dim_seller`, `dim_order_status` |
| `BQ-05` | Payment method mix and monthly trend | `fact_payments`, `dim_payment_type`, `dim_date` |
| `BQ-06` | Credit-card payment value by installment count | `fact_payments`, `dim_payment_type` |
| `BQ-07` | Order status distribution and monthly cancellation rate | `fact_orders`, `dim_order_status`, `vw_monthly_sales` |
| `BQ-08` | On-time delivery rate and delay by customer state | `fact_orders`, `dim_customer` |
| `BQ-09` | Fulfillment stage durations by customer region | `fact_orders`, `dim_customer` |
| `BQ-10` | Review score distribution and monthly satisfaction trend | `fact_reviews`, `dim_date` |
| `BQ-11` | Delivery timeliness vs review scores | `fact_orders` |
| `BQ-12` | Repeat customer share and revenue contribution | `project_reporting.vw_customer_analysis` |
| `BQ-13` | Freight-to-price ratio by category, weight band, and region | `fact_order_items`, `dim_product`, `dim_customer` |
