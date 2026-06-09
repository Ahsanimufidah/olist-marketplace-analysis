-- =========================================================
-- 04_create_tableau_mart_views.sql
-- Olist Marketplace Analysis
-- Purpose: create Tableau-ready mart views
-- =========================================================


-- =========================================================
-- Dashboard 1: Seller Quality Segmentation
-- =========================================================

CREATE OR REPLACE VIEW mart.vw_dashboard1_seller_quality AS
WITH seller_order AS (
    SELECT
        seller_id,
        order_id,
        MAX(seller_city) AS seller_city,
        MAX(seller_state) AS seller_state,
        MAX(seller_region) AS seller_region,
        MAX(is_late_delivery) AS is_late_delivery,
        MAX(delivery_delay_days) AS delivery_delay_days,
        AVG(avg_review_score) AS avg_review_score,
        MAX(is_one_star_review) AS is_one_star_review
    FROM clean.vw_order_item_enriched
    GROUP BY seller_id, order_id
),

seller_order_agg AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS total_orders,
        COUNT(DISTINCT order_id) FILTER (WHERE is_late_delivery IS NOT NULL) AS delivered_orders,
        SUM(is_late_delivery) AS late_orders,
        ROUND(
            SUM(is_late_delivery)::NUMERIC
            / NULLIF(COUNT(DISTINCT order_id) FILTER (WHERE is_late_delivery IS NOT NULL), 0)
            * 100,
            2
        ) AS late_delivery_rate_pct,
        ROUND(AVG(delivery_delay_days) FILTER (WHERE delivery_delay_days > 0), 2) AS avg_delay_days_late_orders,
        ROUND(AVG(avg_review_score), 2) AS avg_seller_rating,
        ROUND(
            SUM(is_one_star_review)::NUMERIC
            / NULLIF(COUNT(DISTINCT order_id) FILTER (WHERE avg_review_score IS NOT NULL), 0)
            * 100,
            2
        ) AS one_star_review_rate_pct
    FROM seller_order
    GROUP BY seller_id
),

seller_item_agg AS (
    SELECT
        seller_id,
        MAX(seller_city) AS seller_city,
        MAX(seller_state) AS seller_state,
        MAX(seller_region) AS seller_region,
        COUNT(*) AS total_order_items,
        COUNT(DISTINCT product_id) AS distinct_products,
        COUNT(DISTINCT product_category_english) AS distinct_categories,
        ROUND(SUM(product_revenue), 2) AS seller_gmv,
        ROUND(SUM(freight_value), 2) AS seller_freight_value,
        ROUND(SUM(total_order_item_value), 2) AS seller_total_order_item_value
    FROM clean.vw_order_item_enriched
    GROUP BY seller_id
),

seller_base AS (
    SELECT
        si.seller_id,
        si.seller_city,
        si.seller_state,
        si.seller_region,
        so.total_orders,
        so.delivered_orders,
        so.late_orders,
        so.late_delivery_rate_pct,
        so.avg_delay_days_late_orders,
        so.avg_seller_rating,
        so.one_star_review_rate_pct,
        si.total_order_items,
        si.distinct_products,
        si.distinct_categories,
        si.seller_gmv,
        si.seller_freight_value,
        si.seller_total_order_item_value
    FROM seller_item_agg si
    LEFT JOIN seller_order_agg so
        ON si.seller_id = so.seller_id
),

seller_ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY seller_gmv DESC) AS seller_gmv_rank,
        COUNT(*) OVER () AS total_sellers
    FROM seller_base
)

SELECT
    *,
    CASE
        WHEN seller_gmv_rank <= CEIL(total_sellers * 0.10) THEN 1
        ELSE 0
    END AS is_top_10pct_seller,

    CASE
        WHEN avg_seller_rating < 3
             OR late_delivery_rate_pct >= 25
        THEN 'Critical'

        WHEN avg_seller_rating < 4
             OR late_delivery_rate_pct >= 10
        THEN 'At-risk'

        WHEN seller_gmv_rank <= CEIL(total_sellers * 0.10)
             AND avg_seller_rating >= 4
             AND late_delivery_rate_pct < 10
        THEN 'Champion'

        ELSE 'Reliable'
    END AS seller_quality_tier

FROM seller_ranked;



-- =========================================================
-- Dashboard 2: Delivery Risk and Review Impact
-- =========================================================

CREATE OR REPLACE VIEW mart.vw_dashboard2_delivery_impact AS
WITH order_base AS (
    SELECT
        order_id,
        MAX(customer_id) AS customer_id,
        MAX(customer_unique_id) AS customer_unique_id,
        MAX(customer_state) AS customer_state,
        MAX(customer_region) AS customer_region,

        MAX(order_purchase_timestamp) AS order_purchase_timestamp,
        MAX(order_purchase_date) AS order_purchase_date,
        MAX(delivered_customer_date) AS delivered_customer_date,
        MAX(estimated_delivery_date) AS estimated_delivery_date,

        COUNT(*) AS order_item_count,
        COUNT(DISTINCT seller_id) AS seller_count,
        COUNT(DISTINCT product_id) AS product_count,
        COUNT(DISTINCT product_category_english) AS category_count,

        ROUND(SUM(product_revenue), 2) AS order_gmv,
        ROUND(SUM(freight_value), 2) AS order_freight_value,
        ROUND(SUM(total_order_item_value), 2) AS order_total_value,

        ROUND(AVG(product_weight_kg), 2) AS avg_product_weight_kg,
        ROUND(AVG(product_volume_cm3), 2) AS avg_product_volume_cm3,

        MAX(is_same_state_delivery) AS is_same_state_delivery,
        MAX(is_late_delivery) AS is_late_delivery,
        MAX(delivery_delay_days) AS delivery_delay_days,
        MAX(delay_bucket) AS delay_bucket,

        AVG(avg_review_score)::NUMERIC(4,2) AS avg_review_score,
        MAX(is_one_star_review) AS is_one_star_review
    FROM clean.vw_order_item_enriched
    WHERE order_status = 'delivered'
      AND delivered_customer_date IS NOT NULL
      AND estimated_delivery_date IS NOT NULL
    GROUP BY order_id
)

SELECT
    *,
    CASE
        WHEN is_same_state_delivery = 0
             AND (avg_product_weight_kg >= 10 OR seller_count > 1)
        THEN 'High risk'

        WHEN is_same_state_delivery = 0
             OR avg_product_weight_kg >= 5
             OR seller_count > 1
        THEN 'Medium risk'

        ELSE 'Low risk'
    END AS delay_risk_level

FROM order_base;



-- =========================================================
-- Dashboard 3: Revenue Concentration and Category Risk
-- =========================================================

CREATE OR REPLACE VIEW mart.vw_dashboard3_category_concentration AS
WITH category_seller AS (
    SELECT
        product_category_english,
        seller_id,
        ROUND(SUM(product_revenue), 2) AS seller_category_gmv
    FROM clean.vw_order_item_enriched
    GROUP BY product_category_english, seller_id
),

category_seller_ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY product_category_english
            ORDER BY seller_category_gmv DESC
        ) AS seller_rank_in_category
    FROM category_seller
),

category_base AS (
    SELECT
        product_category_english,
        COUNT(DISTINCT order_id) AS total_orders,
        COUNT(*) AS total_order_items,
        COUNT(DISTINCT seller_id) AS total_sellers,
        COUNT(DISTINCT product_id) AS total_products,
        ROUND(SUM(product_revenue), 2) AS category_gmv,
        ROUND(SUM(freight_value), 2) AS category_freight_value,
        ROUND(AVG(avg_review_score), 2) AS avg_category_review_score,
        ROUND(
            SUM(is_late_delivery)::NUMERIC
            / NULLIF(COUNT(*) FILTER (WHERE is_late_delivery IS NOT NULL), 0)
            * 100,
            2
        ) AS late_delivery_rate_pct
    FROM clean.vw_order_item_enriched
    GROUP BY product_category_english
),

category_concentration AS (
    SELECT
        cb.*,
        MAX(csr.seller_category_gmv) FILTER (WHERE csr.seller_rank_in_category = 1) AS top_1_seller_gmv,
        SUM(csr.seller_category_gmv) FILTER (WHERE csr.seller_rank_in_category <= 5) AS top_5_seller_gmv
    FROM category_base cb
    LEFT JOIN category_seller_ranked csr
        ON cb.product_category_english = csr.product_category_english
    GROUP BY
        cb.product_category_english,
        cb.total_orders,
        cb.total_order_items,
        cb.total_sellers,
        cb.total_products,
        cb.category_gmv,
        cb.category_freight_value,
        cb.avg_category_review_score,
        cb.late_delivery_rate_pct
),

category_ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY category_gmv DESC) AS category_gmv_rank,
        ROUND(top_1_seller_gmv / NULLIF(category_gmv, 0) * 100, 2) AS top_1_seller_gmv_share_pct,
        ROUND(top_5_seller_gmv / NULLIF(category_gmv, 0) * 100, 2) AS top_5_seller_gmv_share_pct
    FROM category_concentration
)

SELECT
    *,
    CASE
        WHEN category_gmv_rank <= 10
             AND top_5_seller_gmv_share_pct >= 60
        THEN 'High risk'

        WHEN category_gmv_rank <= 10
             AND top_5_seller_gmv_share_pct >= 45
        THEN 'Medium risk'

        WHEN category_gmv_rank <= 15
             AND top_5_seller_gmv_share_pct >= 50
             AND top_1_seller_gmv_share_pct >= 15
        THEN 'Medium risk'

        WHEN category_gmv_rank <= 20
             AND top_5_seller_gmv_share_pct >= 80
             AND total_sellers <= 50
        THEN 'Medium risk'

        ELSE 'Low risk'
    END AS category_risk_level

FROM category_ranked;