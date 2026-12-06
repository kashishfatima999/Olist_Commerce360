-- =====================================================================================
-- Phase 3 Reporting Views (schema project_reporting)
-- Olist Commerce360 | DL3004 Phase 3 | Owner: Member 1 (Kashish Fatima, 24L-2605)
--
-- Creates the three required decision-support views:
--   1. project_reporting.vw_monthly_sales
--   2. project_reporting.vw_customer_analysis
--   3. project_reporting.vw_product_performance
--
-- Idempotent (CREATE OR REPLACE VIEW). Safe to re-run after warehouse & fact loads.
-- =====================================================================================

CREATE SCHEMA IF NOT EXISTS project_reporting;

DROP VIEW IF EXISTS project_reporting.vw_monthly_sales;
DROP VIEW IF EXISTS project_reporting.vw_customer_analysis;
DROP VIEW IF EXISTS project_reporting.vw_product_performance;

-- -------------------------------------------------------------------------------------
-- 1. vw_monthly_sales
-- Grain: One row per calendar year-month present in fact_orders.
-- Excludes cancelled/unavailable orders from revenue KPIs while exposing
-- total_orders_all_statuses and cancelled_orders for operational monitoring (BQ-01, BQ-07).
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE VIEW project_reporting.vw_monthly_sales AS
WITH monthly_base AS (
    SELECT
        d.year,
        d.quarter_num,
        d.year_quarter,
        d.month_num,
        d.month_name,
        d.year_month,
        COUNT(*) AS total_orders_all_statuses,
        COUNT(*) FILTER (WHERE os.status_group = 'Cancelled') AS cancelled_orders,
        COUNT(*) FILTER (WHERE os.status_group <> 'Cancelled') AS valid_orders,
        COUNT(DISTINCT CASE WHEN os.status_group <> 'Cancelled' THEN fo.customer_key END) AS unique_customers,
        COALESCE(SUM(fo.item_count) FILTER (WHERE os.status_group <> 'Cancelled'), 0) AS total_items_sold,
        COALESCE(SUM(fo.order_item_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS item_revenue,
        COALESCE(SUM(fo.order_freight_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS freight_revenue,
        COALESCE(SUM(fo.order_item_value + fo.order_freight_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS gross_revenue,
        COALESCE(SUM(fo.order_payment_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS payment_revenue
    FROM project_dw.fact_orders fo
    JOIN project_dw.dim_date d
        ON d.date_key = fo.order_purchase_date_key
    JOIN project_dw.dim_order_status os
        ON os.order_status_key = fo.order_status_key
    WHERE d.date_key <> -1
    GROUP BY
        d.year, d.quarter_num, d.year_quarter,
        d.month_num, d.month_name, d.year_month
)
SELECT
    year,
    quarter_num,
    year_quarter,
    month_num,
    month_name,
    year_month,
    total_orders_all_statuses,
    cancelled_orders,
    valid_orders,
    unique_customers,
    total_items_sold,
    item_revenue,
    freight_revenue,
    gross_revenue,
    payment_revenue,
    ROUND(
        CASE WHEN valid_orders > 0 THEN item_revenue / valid_orders ELSE 0 END,
        2
    )::numeric(12,2) AS avg_order_value,
    LAG(item_revenue) OVER (ORDER BY year, month_num) AS prev_month_item_revenue,
    ROUND(
        CASE
            WHEN LAG(item_revenue) OVER (ORDER BY year, month_num) > 0
            THEN ((item_revenue - LAG(item_revenue) OVER (ORDER BY year, month_num))
                  / LAG(item_revenue) OVER (ORDER BY year, month_num)) * 100.0
            ELSE NULL
        END,
        2
    )::numeric(12,2) AS mom_revenue_growth_pct
FROM monthly_base
ORDER BY year, month_num;

COMMENT ON VIEW project_reporting.vw_monthly_sales IS
    'Monthly sales, order volume, AOV, and month-over-month revenue growth (excludes cancelled orders from revenue).';


-- -------------------------------------------------------------------------------------
-- 2. vw_customer_analysis
-- Grain: One row per real customer (customer_key <> -1) with at least one order.
-- Supports regional performance, repeat-purchase analysis, and customer segmentation
-- (BQ-03, BQ-08, BQ-11, BQ-12).
-- Note: Negative stage-duration anomalies (DEC-023) are filtered from delivery averages.
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE VIEW project_reporting.vw_customer_analysis AS
WITH cust_orders AS (
    SELECT
        fo.customer_key,
        COUNT(*) AS total_orders,
        COUNT(*) FILTER (WHERE os.status_group <> 'Cancelled') AS valid_orders,
        COUNT(*) FILTER (WHERE fo.is_delivered = 1) AS delivered_orders,
        COUNT(*) FILTER (WHERE os.status_group = 'Cancelled') AS cancelled_orders,
        COALESCE(SUM(fo.item_count) FILTER (WHERE os.status_group <> 'Cancelled'), 0) AS total_items_bought,
        COALESCE(SUM(fo.order_item_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS total_item_spend,
        COALESCE(SUM(fo.order_freight_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS total_freight_spend,
        COALESCE(SUM(fo.order_payment_value) FILTER (WHERE os.status_group <> 'Cancelled'), 0)::numeric(14,2) AS total_payment_spend,
        ROUND(AVG(fo.days_purchase_to_delivery) FILTER (
            WHERE fo.is_delivered = 1 AND fo.days_purchase_to_delivery >= 0
        ), 2)::numeric(7,2) AS avg_delivery_days,
        COUNT(*) FILTER (WHERE fo.is_late = 1) AS late_orders,
        ROUND(AVG(fo.avg_review_score), 2)::numeric(3,2) AS avg_review_score,
        MAX(d.full_date) AS last_purchase_date
    FROM project_dw.fact_orders fo
    JOIN project_dw.dim_order_status os
        ON os.order_status_key = fo.order_status_key
    JOIN project_dw.dim_date d
        ON d.date_key = fo.order_purchase_date_key
    WHERE fo.customer_key <> -1
    GROUP BY fo.customer_key
)
SELECT
    dc.customer_key,
    dc.customer_unique_id,
    dc.customer_zip_code_prefix,
    dc.customer_city,
    dc.customer_state,
    dc.customer_state_name,
    dc.customer_region,
    dc.first_purchase_date,
    co.last_purchase_date,
    co.total_orders,
    co.valid_orders,
    co.delivered_orders,
    co.cancelled_orders,
    (co.total_orders > 1) AS is_repeat_customer,
    co.total_items_bought,
    co.total_item_spend,
    co.total_freight_spend,
    co.total_payment_spend,
    ROUND(
        CASE WHEN co.valid_orders > 0 THEN co.total_item_spend / co.valid_orders ELSE 0 END,
        2
    )::numeric(12,2) AS avg_order_value,
    co.avg_delivery_days,
    co.late_orders,
    co.avg_review_score,
    CASE
        WHEN co.total_orders > 1 AND co.total_item_spend >= 300 THEN 'Repeat High-Value'
        WHEN co.total_orders > 1 THEN 'Repeat Standard'
        WHEN co.total_item_spend >= 300 THEN 'One-Time High-Value'
        ELSE 'One-Time Standard'
    END AS customer_segment
FROM project_dw.dim_customer dc
JOIN cust_orders co
    ON co.customer_key = dc.customer_key;

COMMENT ON VIEW project_reporting.vw_customer_analysis IS
    'Customer-level RFM-style summary, repeat flag, spend, delivery performance, and segmentation.';


-- -------------------------------------------------------------------------------------
-- 3. vw_product_performance
-- Grain: One row per product (product_key <> -1) sold in non-cancelled orders.
-- Supports category/product ranking, revenue share, and freight-to-price ratio (BQ-02, BQ-13).
-- -------------------------------------------------------------------------------------
CREATE OR REPLACE VIEW project_reporting.vw_product_performance AS
WITH prod_agg AS (
    SELECT
        dp.product_key,
        dp.product_id,
        dp.product_category_name_pt,
        dp.product_category_name_en,
        dp.weight_band,
        dp.product_weight_g,
        dp.product_volume_cm3,
        COUNT(DISTINCT foi.order_id) AS order_count,
        SUM(foi.item_quantity) AS units_sold,
        SUM(foi.item_price)::numeric(14,2) AS total_item_revenue,
        SUM(foi.freight_value)::numeric(14,2) AS total_freight_revenue,
        SUM(foi.item_gross_value)::numeric(14,2) AS total_gross_revenue,
        ROUND(AVG(foi.item_price), 2)::numeric(10,2) AS avg_item_price,
        ROUND(AVG(foi.freight_value), 2)::numeric(10,2) AS avg_freight_value
    FROM project_dw.fact_order_items foi
    JOIN project_dw.dim_product dp
        ON dp.product_key = foi.product_key
    JOIN project_dw.dim_order_status os
        ON os.order_status_key = foi.order_status_key
    WHERE dp.product_key <> -1
      AND os.status_group <> 'Cancelled'
    GROUP BY
        dp.product_key, dp.product_id, dp.product_category_name_pt,
        dp.product_category_name_en, dp.weight_band,
        dp.product_weight_g, dp.product_volume_cm3
)
SELECT
    product_key,
    product_id,
    product_category_name_pt,
    product_category_name_en,
    weight_band,
    product_weight_g,
    product_volume_cm3,
    order_count,
    units_sold,
    total_item_revenue,
    total_freight_revenue,
    total_gross_revenue,
    avg_item_price,
    avg_freight_value,
    ROUND(
        CASE WHEN total_item_revenue > 0 THEN total_freight_revenue / total_item_revenue ELSE 0 END,
        4
    )::numeric(8,4) AS freight_to_price_ratio,
    ROUND(
        (total_item_revenue / NULLIF(SUM(total_item_revenue) OVER (PARTITION BY product_category_name_en), 0)) * 100.0,
        4
    )::numeric(8,4) AS category_revenue_share_pct,
    ROUND(
        (total_item_revenue / NULLIF(SUM(total_item_revenue) OVER (), 0)) * 100.0,
        6
    )::numeric(10,6) AS overall_revenue_share_pct,
    RANK() OVER (PARTITION BY product_category_name_en ORDER BY total_item_revenue DESC) AS revenue_rank_in_category
FROM prod_agg;

COMMENT ON VIEW project_reporting.vw_product_performance IS
    'Product-level sales, units sold, freight-to-price ratio, and category/overall revenue share.';
