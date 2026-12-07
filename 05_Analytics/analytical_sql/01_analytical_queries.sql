-- Phase 3 Analytical SQL Queries (BQ-01 to BQ-13)
-- Owner: Member 2 (Aliyah Rasheed, 24L-2544)
-- Schema: project_dw, project_reporting

-- BQ-01: Monthly item sales revenue, order counts, AOV, and MoM growth (Jan 2017 - Aug 2018)
SELECT
    year_month,
    valid_orders,
    unique_customers,
    total_items_sold,
    item_revenue,
    freight_revenue,
    gross_revenue,
    avg_order_value,
    prev_month_item_revenue,
    mom_revenue_growth_pct
FROM project_reporting.vw_monthly_sales
WHERE year_month BETWEEN '2017-01' AND '2018-08'
ORDER BY year, month_num;

-- BQ-02: Top product categories by item sales revenue, units sold, and total revenue share
WITH category_totals AS (
    SELECT
        product_category_name_en,
        SUM(order_count) AS order_count,
        SUM(units_sold) AS units_sold,
        SUM(total_item_revenue)::numeric(14,2) AS item_revenue,
        SUM(total_freight_revenue)::numeric(14,2) AS freight_revenue
    FROM project_reporting.vw_product_performance
    GROUP BY product_category_name_en
)
SELECT
    product_category_name_en,
    order_count,
    units_sold,
    item_revenue,
    freight_revenue,
    ROUND((item_revenue / NULLIF(SUM(item_revenue) OVER (), 0)) * 100.0, 2) AS revenue_share_pct,
    RANK() OVER (ORDER BY item_revenue DESC) AS revenue_rank
FROM category_totals
ORDER BY item_revenue DESC;

-- BQ-03: Customer regions and states by revenue, order count, and average order value (AOV)
SELECT
    dc.customer_region,
    dc.customer_state,
    dc.customer_state_name,
    COUNT(DISTINCT fo.customer_key) AS unique_customers,
    COUNT(*) AS valid_orders,
    SUM(fo.order_item_value)::numeric(14,2) AS item_revenue,
    SUM(fo.order_freight_value)::numeric(14,2) AS freight_revenue,
    ROUND(SUM(fo.order_item_value) / NULLIF(COUNT(*), 0), 2)::numeric(10,2) AS avg_order_value
FROM project_dw.fact_orders fo
JOIN project_dw.dim_customer dc
    ON dc.customer_key = fo.customer_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = fo.order_status_key
WHERE dc.customer_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY dc.customer_region, dc.customer_state, dc.customer_state_name
ORDER BY item_revenue DESC;

-- BQ-04: Seller revenue concentration (top 10% share) and state distribution
WITH seller_sales AS (
    SELECT
        ds.seller_key,
        ds.seller_id,
        ds.seller_region,
        ds.seller_state,
        COUNT(DISTINCT foi.order_id) AS order_count,
        SUM(foi.item_quantity) AS units_sold,
        SUM(foi.item_price)::numeric(14,2) AS seller_revenue
    FROM project_dw.fact_order_items foi
    JOIN project_dw.dim_seller ds
        ON ds.seller_key = foi.seller_key
    JOIN project_dw.dim_order_status os
        ON os.order_status_key = foi.order_status_key
    WHERE ds.seller_key <> -1
      AND os.status_group <> 'Cancelled'
    GROUP BY ds.seller_key, ds.seller_id, ds.seller_region, ds.seller_state
),
seller_deciles AS (
    SELECT
        *,
        NTILE(10) OVER (ORDER BY seller_revenue DESC) AS revenue_decile,
        SUM(seller_revenue) OVER () AS total_seller_revenue
    FROM seller_sales
)
SELECT
    CASE WHEN revenue_decile = 1 THEN 'Top 10% Sellers' ELSE 'Remaining 90% Sellers' END AS seller_tier,
    COUNT(*) AS seller_count,
    SUM(units_sold) AS total_units_sold,
    SUM(seller_revenue)::numeric(14,2) AS tier_revenue,
    ROUND((SUM(seller_revenue) / NULLIF(MAX(total_seller_revenue), 0)) * 100.0, 2) AS revenue_share_pct
FROM seller_deciles
GROUP BY CASE WHEN revenue_decile = 1 THEN 'Top 10% Sellers' ELSE 'Remaining 90% Sellers' END
ORDER BY tier_revenue DESC;

-- BQ-04b: Top 10 seller states by revenue
SELECT
    ds.seller_region,
    ds.seller_state,
    ds.seller_state_name,
    COUNT(DISTINCT ds.seller_key) AS active_sellers,
    SUM(foi.item_quantity) AS units_sold,
    SUM(foi.item_price)::numeric(14,2) AS seller_revenue
FROM project_dw.fact_order_items foi
JOIN project_dw.dim_seller ds
    ON ds.seller_key = foi.seller_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = foi.order_status_key
WHERE ds.seller_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY ds.seller_region, ds.seller_state, ds.seller_state_name
ORDER BY seller_revenue DESC
LIMIT 10;

-- BQ-05: Payment method mix by payment count, amount paid, and monthly share
SELECT
    dpt.payment_method_group,
    dpt.payment_type_name,
    COUNT(*) AS payment_count,
    SUM(fp.payment_value)::numeric(14,2) AS total_payment_value,
    ROUND(AVG(fp.payment_value), 2)::numeric(10,2) AS avg_payment_value,
    ROUND((COUNT(*)::numeric / NULLIF(SUM(COUNT(*)) OVER (), 0)) * 100.0, 2) AS count_share_pct,
    ROUND((SUM(fp.payment_value) / NULLIF(SUM(SUM(fp.payment_value)) OVER (), 0)) * 100.0, 2) AS value_share_pct
FROM project_dw.fact_payments fp
JOIN project_dw.dim_payment_type dpt
    ON dpt.payment_type_key = fp.payment_type_key
WHERE dpt.payment_type_key <> -1
GROUP BY dpt.payment_method_group, dpt.payment_type_name
ORDER BY total_payment_value DESC;

-- BQ-05b: Monthly payment method trend (Jan 2017 - Aug 2018)
SELECT
    d.year_month,
    dpt.payment_method_group,
    COUNT(*) AS payment_count,
    SUM(fp.payment_value)::numeric(14,2) AS total_payment_value
FROM project_dw.fact_payments fp
JOIN project_dw.dim_payment_type dpt
    ON dpt.payment_type_key = fp.payment_type_key
JOIN project_dw.dim_date d
    ON d.date_key = fp.order_purchase_date_key
WHERE d.year_month BETWEEN '2017-01' AND '2018-08'
  AND dpt.payment_type_key <> -1
GROUP BY d.year_month, dpt.payment_method_group
ORDER BY d.year_month, total_payment_value DESC;

-- BQ-06: Average credit-card payment value by installment count
SELECT
    fp.payment_installments,
    COUNT(*) AS transaction_count,
    SUM(fp.payment_value)::numeric(14,2) AS total_payment_value,
    ROUND(AVG(fp.payment_value), 2)::numeric(10,2) AS avg_payment_value,
    MIN(fp.payment_value)::numeric(10,2) AS min_payment_value,
    MAX(fp.payment_value)::numeric(10,2) AS max_payment_value
FROM project_dw.fact_payments fp
JOIN project_dw.dim_payment_type dpt
    ON dpt.payment_type_key = fp.payment_type_key
WHERE dpt.payment_type_code = 'credit_card'
GROUP BY fp.payment_installments
ORDER BY fp.payment_installments;

-- BQ-07: Order status distribution and monthly cancellation rate
SELECT
    os.status_group,
    os.order_status_name,
    COUNT(*) AS order_count,
    ROUND((COUNT(*)::numeric / NULLIF(SUM(COUNT(*)) OVER (), 0)) * 100.0, 2) AS order_share_pct
FROM project_dw.fact_orders fo
JOIN project_dw.dim_order_status os
    ON os.order_status_key = fo.order_status_key
GROUP BY os.status_group, os.order_status_name
ORDER BY order_count DESC;

-- BQ-07b: Monthly cancellation rate (Jan 2017 - Aug 2018)
SELECT
    year_month,
    total_orders_all_statuses,
    cancelled_orders,
    ROUND((cancelled_orders::numeric / NULLIF(total_orders_all_statuses, 0)) * 100.0, 2) AS cancellation_rate_pct
FROM project_reporting.vw_monthly_sales
WHERE year_month BETWEEN '2017-01' AND '2018-08'
ORDER BY year, month_num;

-- BQ-08: On-time delivery rate, average delivery days, and average delay by customer state
SELECT
    dc.customer_region,
    dc.customer_state,
    dc.customer_state_name,
    COUNT(*) AS delivered_orders,
    SUM(CASE WHEN fo.is_late = 0 THEN 1 ELSE 0 END) AS on_time_orders,
    SUM(fo.is_late) AS late_orders,
    ROUND((SUM(CASE WHEN fo.is_late = 0 THEN 1 ELSE 0 END)::numeric / NULLIF(COUNT(*), 0)) * 100.0, 2) AS on_time_rate_pct,
    ROUND(AVG(fo.days_purchase_to_delivery), 2)::numeric(7,2) AS avg_delivery_days,
    ROUND(AVG(fo.delivery_delay_days), 2)::numeric(7,2) AS avg_delay_days
FROM project_dw.fact_orders fo
JOIN project_dw.dim_customer dc
    ON dc.customer_key = fo.customer_key
WHERE fo.is_delivered = 1
  AND dc.customer_key <> -1
GROUP BY dc.customer_region, dc.customer_state, dc.customer_state_name
ORDER BY on_time_rate_pct ASC, delivered_orders DESC;

-- BQ-09: Fulfillment stage duration breakdown by customer region
-- Negative stage durations (DEC-023) are excluded from stage averages.
SELECT
    dc.customer_region,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(CASE WHEN fo.days_purchase_to_approval >= 0 THEN fo.days_purchase_to_approval END), 2)::numeric(7,2) AS avg_approval_days,
    ROUND(AVG(CASE WHEN fo.days_approval_to_carrier >= 0 THEN fo.days_approval_to_carrier END), 2)::numeric(7,2) AS avg_seller_handling_days,
    ROUND(AVG(CASE WHEN fo.days_carrier_to_customer >= 0 THEN fo.days_carrier_to_customer END), 2)::numeric(7,2) AS avg_carrier_transit_days,
    ROUND(AVG(CASE WHEN fo.days_purchase_to_delivery >= 0 THEN fo.days_purchase_to_delivery END), 2)::numeric(7,2) AS avg_total_delivery_days
FROM project_dw.fact_orders fo
JOIN project_dw.dim_customer dc
    ON dc.customer_key = fo.customer_key
WHERE fo.is_delivered = 1
  AND dc.customer_key <> -1
GROUP BY dc.customer_region
ORDER BY avg_total_delivery_days DESC;

-- BQ-10: Review score distribution and monthly satisfaction trend
SELECT
    review_score,
    COUNT(*) AS review_count,
    ROUND((COUNT(*)::numeric / NULLIF(SUM(COUNT(*)) OVER (), 0)) * 100.0, 2) AS score_share_pct,
    SUM(has_comment_message) AS reviews_with_comment
FROM project_dw.fact_reviews
GROUP BY review_score
ORDER BY review_score DESC;

-- BQ-10b: Monthly average review score and low-score (1-2) share (Jan 2017 - Aug 2018)
SELECT
    d.year_month,
    COUNT(*) AS review_count,
    ROUND(AVG(fr.review_score), 2)::numeric(4,2) AS avg_review_score,
    ROUND((COUNT(*) FILTER (WHERE fr.review_score <= 2)::numeric / NULLIF(COUNT(*), 0)) * 100.0, 2) AS low_score_share_pct,
    ROUND((AVG(fr.response_hours)), 2)::numeric(8,2) AS avg_response_hours
FROM project_dw.fact_reviews fr
JOIN project_dw.dim_date d
    ON d.date_key = fr.review_creation_date_key
WHERE d.year_month BETWEEN '2017-01' AND '2018-08'
GROUP BY d.year_month
ORDER BY d.year_month;

-- BQ-11: Delivery timeliness (on-time vs late) associated with review scores
SELECT
    CASE WHEN fo.is_late = 1 THEN 'Late' ELSE 'On-Time' END AS delivery_timeliness,
    COUNT(*) AS reviewed_orders,
    ROUND(AVG(fo.avg_review_score), 2)::numeric(4,2) AS mean_review_score,
    ROUND(AVG(fo.delivery_delay_days), 2)::numeric(7,2) AS avg_delay_days,
    COUNT(*) FILTER (WHERE fo.avg_review_score <= 2) AS low_score_orders,
    ROUND((COUNT(*) FILTER (WHERE fo.avg_review_score <= 2)::numeric / NULLIF(COUNT(*), 0)) * 100.0, 2) AS low_score_order_pct
FROM project_dw.fact_orders fo
WHERE fo.is_delivered = 1
  AND fo.review_count > 0
GROUP BY CASE WHEN fo.is_late = 1 THEN 'Late' ELSE 'On-Time' END
ORDER BY delivery_timeliness DESC;

-- BQ-12: Repeat vs one-time customer retention and revenue contribution
SELECT
    CASE WHEN is_repeat_customer THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS buyer_type,
    COUNT(*) AS customer_count,
    ROUND((COUNT(*)::numeric / NULLIF(SUM(COUNT(*)) OVER (), 0)) * 100.0, 2) AS customer_share_pct,
    SUM(valid_orders) AS total_valid_orders,
    SUM(total_item_spend)::numeric(14,2) AS total_item_revenue,
    ROUND((SUM(total_item_spend) / NULLIF(SUM(SUM(total_item_spend)) OVER (), 0)) * 100.0, 2) AS revenue_share_pct,
    ROUND(AVG(avg_order_value), 2)::numeric(10,2) AS mean_customer_aov
FROM project_reporting.vw_customer_analysis
GROUP BY is_repeat_customer
ORDER BY total_item_revenue DESC;

-- BQ-13: Freight-to-price ratio by product category, weight band, and customer region
SELECT
    dp.product_category_name_en,
    dp.weight_band,
    dc.customer_region,
    COUNT(*) AS items_sold,
    SUM(foi.item_price)::numeric(14,2) AS item_revenue,
    SUM(foi.freight_value)::numeric(14,2) AS freight_revenue,
    ROUND(SUM(foi.freight_value) / NULLIF(SUM(foi.item_price), 0), 4)::numeric(8,4) AS freight_to_price_ratio
FROM project_dw.fact_order_items foi
JOIN project_dw.dim_product dp
    ON dp.product_key = foi.product_key
JOIN project_dw.dim_customer dc
    ON dc.customer_key = foi.customer_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = foi.order_status_key
WHERE dp.product_key <> -1
  AND dc.customer_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY dp.product_category_name_en, dp.weight_band, dc.customer_region
HAVING COUNT(*) >= 20
ORDER BY freight_to_price_ratio DESC, item_revenue DESC;
