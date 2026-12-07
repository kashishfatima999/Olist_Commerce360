-- Phase 3 OLAP Queries: ROLLUP, CUBE, and GROUPING SETS
-- Owner: Member 2 (Aliyah Rasheed, 24L-2544)
-- Schema: project_dw

-- 1. ROLLUP Hierarchy: Customer Region -> Product Category -> Product
-- Provides product detail, category subtotals, regional subtotals, and grand total.
SELECT
    CASE
        WHEN GROUPING(dc.customer_region) = 1 THEN 'ALL REGIONS (GRAND TOTAL)'
        ELSE dc.customer_region
    END AS customer_region,
    CASE
        WHEN GROUPING(dp.product_category_name_en) = 1 THEN 'ALL CATEGORIES'
        ELSE dp.product_category_name_en
    END AS product_category,
    CASE
        WHEN GROUPING(dp.product_id) = 1 THEN 'ALL PRODUCTS'
        ELSE dp.product_id
    END AS product_id,
    GROUPING(dc.customer_region) AS grp_region,
    GROUPING(dp.product_category_name_en) AS grp_category,
    GROUPING(dp.product_id) AS grp_product,
    COUNT(DISTINCT foi.order_id) AS order_count,
    SUM(foi.item_quantity) AS units_sold,
    SUM(foi.item_price)::numeric(14,2) AS item_revenue,
    SUM(foi.freight_value)::numeric(14,2) AS freight_revenue,
    SUM(foi.item_gross_value)::numeric(14,2) AS gross_revenue
FROM project_dw.fact_order_items foi
JOIN project_dw.dim_customer dc
    ON dc.customer_key = foi.customer_key
JOIN project_dw.dim_product dp
    ON dp.product_key = foi.product_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = foi.order_status_key
WHERE dc.customer_key <> -1
  AND dp.product_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY ROLLUP (dc.customer_region, dp.product_category_name_en, dp.product_id)
HAVING GROUPING(dp.product_id) = 1 OR SUM(foi.item_price) >= 5000
ORDER BY
    GROUPING(dc.customer_region) DESC,
    dc.customer_region,
    GROUPING(dp.product_category_name_en) DESC,
    item_revenue DESC;

-- 2. ROLLUP Hierarchy: Calendar Year -> Quarter -> Month
SELECT
    CASE WHEN GROUPING(dd.year) = 1 THEN 'ALL YEARS' ELSE dd.year::text END AS calendar_year,
    CASE WHEN GROUPING(dd.year_quarter) = 1 THEN 'ALL QUARTERS' ELSE dd.year_quarter END AS year_quarter,
    CASE WHEN GROUPING(dd.year_month) = 1 THEN 'ALL MONTHS' ELSE dd.year_month END AS year_month,
    COUNT(*) AS valid_orders,
    SUM(fo.item_count) AS items_sold,
    SUM(fo.order_item_value)::numeric(14,2) AS item_revenue,
    SUM(fo.order_freight_value)::numeric(14,2) AS freight_revenue,
    ROUND(AVG(fo.order_item_value), 2)::numeric(10,2) AS avg_order_value
FROM project_dw.fact_orders fo
JOIN project_dw.dim_date dd
    ON dd.date_key = fo.order_purchase_date_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = fo.order_status_key
WHERE dd.date_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY ROLLUP (dd.year, dd.year_quarter, dd.year_month)
ORDER BY
    GROUPING(dd.year),
    dd.year,
    GROUPING(dd.year_quarter),
    dd.year_quarter,
    GROUPING(dd.year_month),
    dd.year_month;

-- 3. CUBE Cross-Tabulation: Customer Region x Payment Method Group (Channel)
-- Evaluates all combinations of region and payment channel plus marginal totals.
SELECT
    CASE
        WHEN GROUPING(dc.customer_region) = 1 THEN 'ALL REGIONS'
        ELSE dc.customer_region
    END AS customer_region,
    CASE
        WHEN GROUPING(dpt.payment_method_group) = 1 THEN 'ALL PAYMENT CHANNELS'
        ELSE dpt.payment_method_group
    END AS payment_channel,
    GROUPING(dc.customer_region) AS grp_region,
    GROUPING(dpt.payment_method_group) AS grp_channel,
    COUNT(*) AS payment_transactions,
    COUNT(DISTINCT fp.order_id) AS distinct_orders,
    SUM(fp.payment_value)::numeric(14,2) AS total_payment_value,
    ROUND(AVG(fp.payment_value), 2)::numeric(10,2) AS avg_payment_value,
    ROUND(AVG(fp.payment_installments), 2)::numeric(5,2) AS avg_installments
FROM project_dw.fact_payments fp
JOIN project_dw.dim_customer dc
    ON dc.customer_key = fp.customer_key
JOIN project_dw.dim_payment_type dpt
    ON dpt.payment_type_key = fp.payment_type_key
WHERE dc.customer_key <> -1
  AND dpt.payment_type_key <> -1
GROUP BY CUBE (dc.customer_region, dpt.payment_method_group)
ORDER BY
    GROUPING(dc.customer_region),
    dc.customer_region,
    GROUPING(dpt.payment_method_group),
    total_payment_value DESC;

-- 4. CUBE Cross-Tabulation: Customer Region x Product Weight Band
-- Evaluates freight burden and revenue across all region and weight band combinations.
SELECT
    CASE
        WHEN GROUPING(dc.customer_region) = 1 THEN 'ALL REGIONS'
        ELSE dc.customer_region
    END AS customer_region,
    CASE
        WHEN GROUPING(dp.weight_band) = 1 THEN 'ALL WEIGHT BANDS'
        ELSE dp.weight_band
    END AS weight_band,
    SUM(foi.item_quantity) AS units_sold,
    SUM(foi.item_price)::numeric(14,2) AS item_revenue,
    SUM(foi.freight_value)::numeric(14,2) AS freight_revenue,
    ROUND(SUM(foi.freight_value) / NULLIF(SUM(foi.item_price), 0), 4)::numeric(8,4) AS freight_to_price_ratio
FROM project_dw.fact_order_items foi
JOIN project_dw.dim_customer dc
    ON dc.customer_key = foi.customer_key
JOIN project_dw.dim_product dp
    ON dp.product_key = foi.product_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = foi.order_status_key
WHERE dc.customer_key <> -1
  AND dp.product_key <> -1
  AND os.status_group <> 'Cancelled'
GROUP BY CUBE (dc.customer_region, dp.weight_band)
ORDER BY
    GROUPING(dc.customer_region),
    dc.customer_region,
    GROUPING(dp.weight_band),
    item_revenue DESC;

-- 5. GROUPING SETS: Executive Multi-Slice Summary (Region, Status Group, Overall)
SELECT
    COALESCE(dc.customer_region, 'ALL REGIONS') AS customer_region,
    COALESCE(os.status_group, 'ALL STATUSES') AS status_group,
    COUNT(*) AS order_count,
    SUM(fo.order_item_value)::numeric(14,2) AS item_revenue,
    ROUND(AVG(fo.days_purchase_to_delivery) FILTER (
        WHERE fo.is_delivered = 1 AND fo.days_purchase_to_delivery >= 0
    ), 2)::numeric(7,2) AS avg_delivery_days,
    ROUND(AVG(fo.avg_review_score), 2)::numeric(4,2) AS avg_review_score
FROM project_dw.fact_orders fo
JOIN project_dw.dim_customer dc
    ON dc.customer_key = fo.customer_key
JOIN project_dw.dim_order_status os
    ON os.order_status_key = fo.order_status_key
WHERE dc.customer_key <> -1
GROUP BY GROUPING SETS (
    (dc.customer_region),
    (os.status_group),
    ()
)
ORDER BY
    GROUPING(dc.customer_region),
    GROUPING(os.status_group),
    order_count DESC;
