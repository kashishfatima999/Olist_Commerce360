-- =====================================================================================
-- Phase 3 Query Optimization: Secondary Indexes (schema project_dw)
-- Olist Commerce360 | DL3004 Phase 3 | Owner: Member 1 (Kashish Fatima, 24L-2605)
--
-- Applied AFTER capturing unindexed EXPLAIN ANALYZE baselines (DEC-034, DEC-038).
-- Never edit into 04_Data_Warehouse/warehouse.sql (keeps Phase 2 baseline tests intact).
-- Idempotent (CREATE INDEX IF NOT EXISTS).
-- =====================================================================================

-- 1. fact_order_items (112,650 rows): foreign-key & analytical filter indexes
CREATE INDEX IF NOT EXISTS idx_fact_order_items_purchase_date
    ON project_dw.fact_order_items (order_purchase_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_items_product
    ON project_dw.fact_order_items (product_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_items_seller
    ON project_dw.fact_order_items (seller_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_items_customer
    ON project_dw.fact_order_items (customer_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_items_status
    ON project_dw.fact_order_items (order_status_key);

-- 2. fact_orders (99,441 rows): foreign-key & SLA composite indexes
CREATE INDEX IF NOT EXISTS idx_fact_orders_customer
    ON project_dw.fact_orders (customer_key);

CREATE INDEX IF NOT EXISTS idx_fact_orders_purchase_date
    ON project_dw.fact_orders (order_purchase_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_orders_status
    ON project_dw.fact_orders (order_status_key);

CREATE INDEX IF NOT EXISTS idx_fact_orders_delivered_late
    ON project_dw.fact_orders (is_delivered, is_late);

-- 3. fact_payments (103,886 rows): foreign-key indexes
CREATE INDEX IF NOT EXISTS idx_fact_payments_purchase_date
    ON project_dw.fact_payments (order_purchase_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_payments_type
    ON project_dw.fact_payments (payment_type_key);

CREATE INDEX IF NOT EXISTS idx_fact_payments_customer
    ON project_dw.fact_payments (customer_key);

-- 4. fact_reviews (99,224 rows): foreign-key indexes
CREATE INDEX IF NOT EXISTS idx_fact_reviews_creation_date
    ON project_dw.fact_reviews (review_creation_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_reviews_customer
    ON project_dw.fact_reviews (customer_key);

-- 5. Dimension filter & grouping indexes
CREATE INDEX IF NOT EXISTS idx_dim_product_category_en
    ON project_dw.dim_product (product_category_name_en);

CREATE INDEX IF NOT EXISTS idx_dim_customer_region_state
    ON project_dw.dim_customer (customer_region, customer_state);

CREATE INDEX IF NOT EXISTS idx_dim_date_year_month
    ON project_dw.dim_date (year_month);

-- Refresh planner statistics after index creation
ANALYZE project_dw.dim_date;
ANALYZE project_dw.dim_customer;
ANALYZE project_dw.dim_product;
ANALYZE project_dw.dim_seller;
ANALYZE project_dw.dim_payment_type;
ANALYZE project_dw.dim_order_status;
ANALYZE project_dw.fact_order_items;
ANALYZE project_dw.fact_orders;
ANALYZE project_dw.fact_payments;
ANALYZE project_dw.fact_reviews;
