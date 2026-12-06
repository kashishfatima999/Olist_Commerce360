# Phase 3 EXPLAIN ANALYZE Before/After Benchmark

Generated: 2026-12-06T18:20:09+00:00 | Server: PostgreSQL 17.10 | Database: `olist_commerce360` | Secondary indexes: 17

| Query | Before Time (ms) | After Time (ms) | Time Change | Before Cost | After Cost | Cost Change |
|---|---:|---:|---:|---:|---:|---:|
| `Q1_product_sales_lookup` | 7.036 | 0.144 | +97.95% | 3019.81 | 56.43 | +98.13% |
| `Q2_customer_order_history` | 7.570 | 0.290 | +96.17% | 3695.37 | 229.24 | +93.80% |
| `Q3_late_deliveries_date_range` | 145.934 | 2.909 | +98.01% | 5374.14 | 2837.41 | +47.20% |
| `Q4_seller_date_range_items` | 157.848 | 0.930 | +99.41% | 4071.20 | 554.26 | +86.39% |
| `Q5_voucher_payments_window` | 8.919 | 2.332 | +73.85% | 2899.68 | 1870.34 | +35.50% |
