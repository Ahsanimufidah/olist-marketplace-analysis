-- =========================================================
-- 03_validation_checks.sql
-- Olist Marketplace Analysis
-- Purpose: validate raw upload, clean view, and core metrics
-- =========================================================


-- 1. Raw table row-count validation
SELECT 'olist_orders' AS table_name, COUNT(*) AS row_count FROM raw.olist_orders
UNION ALL
SELECT 'olist_order_items', COUNT(*) FROM raw.olist_order_items
UNION ALL
SELECT 'olist_order_payments', COUNT(*) FROM raw.olist_order_payments
UNION ALL
SELECT 'olist_order_reviews', COUNT(*) FROM raw.olist_order_reviews
UNION ALL
SELECT 'olist_customers', COUNT(*) FROM raw.olist_customers
UNION ALL
SELECT 'olist_sellers', COUNT(*) FROM raw.olist_sellers
UNION ALL
SELECT 'olist_products', COUNT(*) FROM raw.olist_products
UNION ALL
SELECT 'olist_geolocation', COUNT(*) FROM raw.olist_geolocation
UNION ALL
SELECT 'product_category_translation', COUNT(*) FROM raw.product_category_translation;


-- 2. Clean analytical view structure validation
SELECT
    COUNT(*) AS clean_row_count,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(DISTINCT seller_id) AS distinct_sellers,
    COUNT(DISTINCT product_id) AS distinct_products,
    COUNT(DISTINCT customer_id) AS distinct_customers,
    COUNT(DISTINCT product_category_english) AS distinct_categories
FROM clean.vw_order_item_enriched;


-- 3. Financial validation from clean item-level view
SELECT
    ROUND(SUM(product_revenue), 2) AS total_gmv_product_revenue,
    ROUND(SUM(freight_value), 2) AS total_freight_value,
    ROUND(SUM(total_order_item_value), 2) AS total_order_item_value
FROM clean.vw_order_item_enriched;


-- 4. Payment validation from raw payment table
-- Note: payment value is validated from raw payments because payment totals
-- can be duplicated if joined directly to order-item-level data.
SELECT
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM raw.olist_order_payments;


-- 5. Delivery validation from raw orders table
WITH delivered_orders AS (
    SELECT
        order_id,
        order_delivered_customer_date::DATE AS delivered_date,
        order_estimated_delivery_date::DATE AS estimated_date,
        (order_delivered_customer_date::DATE - order_estimated_delivery_date::DATE) AS delay_days
    FROM raw.olist_orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)

SELECT
    COUNT(*) AS delivered_orders_with_dates,
    COUNT(*) FILTER (WHERE delay_days > 0) AS late_delivered_orders,
    ROUND(
        COUNT(*) FILTER (WHERE delay_days > 0)::NUMERIC / COUNT(*) * 100,
        2
    ) AS late_delivery_rate_pct,
    ROUND(
        AVG(delay_days) FILTER (WHERE delay_days > 0),
        2
    ) AS avg_delay_days_late_orders
FROM delivered_orders;


-- 6. Review validation from raw review table
SELECT
    COUNT(*) AS review_records,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    COUNT(*) FILTER (WHERE review_score = 1) AS one_star_reviews,
    ROUND(
        COUNT(*) FILTER (WHERE review_score = 1)::NUMERIC / COUNT(*) * 100,
        2
    ) AS one_star_review_rate_pct
FROM raw.olist_order_reviews;


-- 7. Dashboard 1 mart validation
SELECT
    COUNT(*) AS seller_rows,
    ROUND(SUM(seller_gmv), 2) AS total_seller_gmv,
    ROUND(SUM(seller_gmv) FILTER (WHERE is_top_10pct_seller = 1), 2) AS top_10pct_seller_gmv,
    ROUND(
        SUM(seller_gmv) FILTER (WHERE is_top_10pct_seller = 1)
        / SUM(seller_gmv) * 100,
        2
    ) AS top_10pct_seller_gmv_share_pct,
    ROUND(AVG(avg_seller_rating), 2) AS avg_seller_rating
FROM mart.vw_dashboard1_seller_quality;


-- 8. Dashboard 2 mart validation
SELECT
    COUNT(*) AS delivered_order_rows,
    COUNT(*) FILTER (WHERE is_late_delivery = 1) AS late_orders,
    ROUND(
        COUNT(*) FILTER (WHERE is_late_delivery = 1)::NUMERIC / COUNT(*) * 100,
        2
    ) AS late_delivery_rate_pct,
    ROUND(
        AVG(delivery_delay_days) FILTER (WHERE delivery_delay_days > 0),
        2
    ) AS avg_delay_days_late_orders,
    ROUND(AVG(avg_review_score), 2) AS avg_review_score,
    ROUND(
        COUNT(*) FILTER (WHERE is_one_star_review = 1)::NUMERIC / COUNT(*) * 100,
        2
    ) AS one_star_review_rate_pct
FROM mart.vw_dashboard2_delivery_impact;


-- 9. Dashboard 3 mart validation
SELECT
    COUNT(*) AS category_rows,
    ROUND(SUM(category_gmv), 2) AS total_category_gmv,
    COUNT(*) FILTER (WHERE category_risk_level = 'High risk') AS high_risk_categories,
    COUNT(*) FILTER (WHERE category_risk_level = 'Medium risk') AS medium_risk_categories,
    COUNT(*) FILTER (WHERE category_risk_level = 'Low risk') AS low_risk_categories
FROM mart.vw_dashboard3_category_concentration;