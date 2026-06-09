CREATE OR REPLACE VIEW clean.vw_order_item_enriched AS
WITH review_agg AS (
    SELECT
        order_id,
        AVG(review_score)::NUMERIC(4,2) AS avg_review_score,
        COUNT(*) AS review_count,
        MIN(review_score) AS min_review_score,
        MAX(review_score) AS max_review_score
    FROM raw.olist_order_reviews
    GROUP BY order_id
),

payment_agg AS (
    SELECT
        order_id,
        SUM(payment_value)::NUMERIC(12,2) AS total_payment_value,
        COUNT(*) AS payment_records,
        MAX(payment_installments) AS max_payment_installments,
        STRING_AGG(DISTINCT payment_type, ', ') AS payment_types
    FROM raw.olist_order_payments
    GROUP BY order_id
)

SELECT
    oi.order_id,
    oi.order_item_id,
    o.customer_id,
    c.customer_unique_id,
    oi.product_id,
    oi.seller_id,

    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    o.order_purchase_timestamp::DATE AS order_purchase_date,
    o.order_delivered_customer_date::DATE AS delivered_customer_date,
    o.order_estimated_delivery_date::DATE AS estimated_delivery_date,

    EXTRACT(YEAR FROM o.order_purchase_timestamp)::INT AS order_year,
    EXTRACT(MONTH FROM o.order_purchase_timestamp)::INT AS order_month,

    oi.shipping_limit_date,
    oi.price::NUMERIC(12,2) AS product_revenue,
    oi.freight_value::NUMERIC(12,2) AS freight_value,
    (oi.price + oi.freight_value)::NUMERIC(12,2) AS total_order_item_value,

    pa.total_payment_value,
    pa.payment_records,
    pa.max_payment_installments,
    pa.payment_types,

    ra.avg_review_score,
    ra.review_count,
    ra.min_review_score,
    ra.max_review_score,

    CASE
        WHEN ra.avg_review_score = 1 THEN 1
        ELSE 0
    END AS is_one_star_review,

    c.customer_city,
    c.customer_state,

    CASE
        WHEN c.customer_state IN ('AC','AP','AM','PA','RO','RR','TO') THEN 'North'
        WHEN c.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Northeast'
        WHEN c.customer_state IN ('DF','GO','MT','MS') THEN 'Central-West'
        WHEN c.customer_state IN ('ES','MG','RJ','SP') THEN 'Southeast'
        WHEN c.customer_state IN ('PR','RS','SC') THEN 'South'
        ELSE 'Unknown'
    END AS customer_region,

    s.seller_city,
    s.seller_state,

    CASE
        WHEN s.seller_state IN ('AC','AP','AM','PA','RO','RR','TO') THEN 'North'
        WHEN s.seller_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Northeast'
        WHEN s.seller_state IN ('DF','GO','MT','MS') THEN 'Central-West'
        WHEN s.seller_state IN ('ES','MG','RJ','SP') THEN 'Southeast'
        WHEN s.seller_state IN ('PR','RS','SC') THEN 'South'
        ELSE 'Unknown'
    END AS seller_region,

    CASE
        WHEN c.customer_state = s.seller_state THEN 1
        ELSE 0
    END AS is_same_state_delivery,

    p.product_category_name,
    COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS product_category_english,

    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,
    p.product_weight_g,
    (p.product_weight_g / 1000.0)::NUMERIC(12,2) AS product_weight_kg,

    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,

    (p.product_length_cm * p.product_height_cm * p.product_width_cm) AS product_volume_cm3,

    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_estimated_delivery_date IS NOT NULL
        THEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE)
        ELSE NULL
    END AS delivery_delay_days,

    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date::DATE > o.order_estimated_delivery_date::DATE
        THEN 1
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date::DATE <= o.order_estimated_delivery_date::DATE
        THEN 0
        ELSE NULL
    END AS is_late_delivery,

    CASE
        WHEN o.order_status <> 'delivered' OR o.order_delivered_customer_date IS NULL THEN 'Not delivered'
        WHEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE) <= 0 THEN 'On time / early'
        WHEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE) BETWEEN 1 AND 3 THEN '1-3 days late'
        WHEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE) BETWEEN 4 AND 6 THEN '4-6 days late'
        WHEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE) BETWEEN 7 AND 14 THEN '7-14 days late'
        WHEN (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE) >= 15 THEN '15+ days late'
        ELSE 'Unknown'
    END AS delay_bucket

FROM raw.olist_order_items oi
LEFT JOIN raw.olist_orders o
    ON oi.order_id = o.order_id
LEFT JOIN raw.olist_customers c
    ON o.customer_id = c.customer_id
LEFT JOIN raw.olist_sellers s
    ON oi.seller_id = s.seller_id
LEFT JOIN raw.olist_products p
    ON oi.product_id = p.product_id
LEFT JOIN raw.product_category_translation t
    ON p.product_category_name = t.product_category_name
LEFT JOIN review_agg ra
    ON oi.order_id = ra.order_id
LEFT JOIN payment_agg pa
    ON oi.order_id = pa.order_id;