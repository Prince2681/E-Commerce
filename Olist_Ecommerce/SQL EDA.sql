/*-------Checking Data Type-----------------------*/
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'e-commerce'
ORDER BY table_name, ordinal_position;
/*----------Checking number of records in each Table-----------------------*/
select 'orders' as table_name, count(*) as total_rows from olist_orders_dataset
union all 
select 'customers',count(*) from olist_customers_dataset
union all
select 'order_items',count(*) from olist_order_items_dataset
union all
select 'payments', count(*) from olist_order_payments_dataset
union all 
select 'reviews',count(*) from olist_order_reviews_dataset
union all
select 'products',count(*) from olist_products_dataset
union all
select 'sellers',count(*) from olist_sellers_dataset
union all 
select 'geolocation',count(*) from olist_geolocation_dataset
union all 
select 'category_translation', count(*) from product_category_name_translation;

/*---------------Checking Null Values----------------------------*/
select * from olist_orders_dataset limit 2; 
select count(*) as total_rows,
sum(case when order_id is null then 1 else 0 end) as missing_order_id, 
sum(case when customer_id is null then 1 else 0 end) as missing_customer_id,
sum(case when order_status is null then 1 else 0 end) as missing_order_status,
sum(case when order_purchase_timestamp is null then 1 else 0 end) as missing_purchase_date,
sum(case when order_approved_at is null then 1 else 0 end) as missing_approved_date, 
sum(case when order_delivered_carrier_date is null then 1 else 0 end) as missing_carrier_date, 
sum(case when order_delivered_customer_date is null then 1 else 0 end) as missing_customer_date,
sum(case when order_estimated_delivery_date is null then 1 else 0 end) as missing_estimated_date 
 from olist_orders_dataset;
 
select count(*) as total_rows,
sum(case when product_id is null then 1 else 0 end) as missing_product_id, 
sum(case when seller_id is null then 1 else 0 end) as missing_seller_id, 
sum(case when price is null then 1 else 0 end) as missing_price,
sum(case when freight_value is null then 1 else 0 end) as missing_freight
from olist_order_items_dataset;

/*-------------------Checking order status distribution----------------------*/
select order_status, count(*) from olist_orders_dataset 
group by order_status;

/*--------------------Validating delivery timestamps-------------------*/
select count(*) as `Invalid delivery records`
from olist_orders_dataset
where order_delivered_customer_date < order_delivered_carrier_date
or order_delivered_carrier_date < order_purchase_timestamp;

/*-------------------Finding Duplicate Primary key --------------------*/
select order_id, count(*) as `record count`
from olist_orders_dataset
group by order_id
having count(*) > 1;

select customer_id, count(*) as `record count`
from olist_customers_dataset
group by customer_id
having count(*) > 1;

select seller_id, count(*) as `record count`
from olist_sellers_dataset
group by seller_id
having count(*) > 1;

/* Order Summary */
CREATE OR REPLACE VIEW vw_order_summary AS
WITH item_summary AS (
    SELECT
        order_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT seller_id) AS unique_sellers,
        SUM(price) AS item_revenue,
        SUM(freight_value) AS total_freight
    FROM olist_order_items_dataset
    GROUP BY order_id
),
payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment,
        COUNT(*) AS payment_records,
        GROUP_CONCAT(DISTINCT payment_type ORDER BY payment_type SEPARATOR ',') AS payment_methods
    FROM olist_order_payments_dataset
    GROUP BY order_id
),
review_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS avg_review_score,
        COUNT(*) AS total_reviews
    FROM olist_order_reviews_dataset
    GROUP BY order_id
),
orders_cleaned AS (
    SELECT
        order_id,
        customer_id,
        order_status,
        CAST(NULLIF(order_purchase_timestamp, '') AS DATETIME) AS order_purchase_timestamp,
        CAST(NULLIF(order_approved_at, '') AS DATETIME) AS order_approved_at,
        CAST(NULLIF(order_delivered_carrier_date, '') AS DATETIME) AS order_delivered_carrier_date,
        cast(nullif(`olist_orders_dataset`.`order_delivered_customer_date`,'') as datetime) AS `order_delivered_customer_date`,
		cast(nullif(`olist_orders_dataset`.`order_estimated_delivery_date`,'') as datetime) AS `order_estimated_delivery_date`

    FROM olist_orders_dataset
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    /* Item information */
    COALESCE(i.total_items, 0) AS total_items,
    COALESCE(i.unique_products, 0) AS unique_products,
    COALESCE(i.unique_sellers, 0) AS unique_sellers,

    /* Revenue and freight */
    COALESCE(i.item_revenue, 0) AS item_revenue,
    COALESCE(i.total_freight, 0) AS total_freight,
    COALESCE(i.item_revenue, 0) + COALESCE(i.total_freight, 0) AS order_value,

    /* Payment information */
    p.total_payment,
    p.payment_records,
    p.payment_methods,

    /* Review information */
    r.avg_review_score,
    COALESCE(r.total_reviews, 0) AS total_reviews,

    /* Delivery performance classification */
    CASE
        WHEN o.order_status <> 'delivered' THEN 'Not delivered'
        WHEN o.order_delivered_customer_date IS NULL
             OR o.order_estimated_delivery_date IS NULL THEN 'Delivery data missing'
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'On Time'
        ELSE 'Late'
    END AS delivery_status,

    /* Delivery time in days */
    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_purchase_timestamp IS NOT NULL
             AND o.order_delivered_customer_date >= o.order_purchase_timestamp
             AND (
                 o.order_delivered_carrier_date IS NULL
                 OR o.order_delivered_carrier_date >= o.order_purchase_timestamp
             )
             AND (
                 o.order_delivered_carrier_date IS NULL
                 OR o.order_delivered_customer_date >= o.order_delivered_carrier_date
             )
        THEN ROUND(
            TIMESTAMPDIFF(SECOND, o.order_purchase_timestamp, o.order_delivered_customer_date) / 86400.0,
            2
        )
        ELSE NULL
    END AS delivery_days
FROM orders_cleaned o
LEFT JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id
LEFT JOIN item_summary i
    ON o.order_id = i.order_id
LEFT JOIN payment_summary p
    ON o.order_id = p.order_id
LEFT JOIN review_summary r
    ON o.order_id = r.order_id;
    
select count(*) as total_rows,
count(distinct order_id) as unique_orders
from vw_order_summary;    

select * from vw_order_summary 
limit 10;

/*------------------ Product summary view------------------------ */
CREATE OR REPLACE VIEW vw_product_summary AS
SELECT
    /* Order item information */
    oi.order_id,
    oi.order_item_id,

    /* Customer information */
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,

    /* Order information */
    o.order_status,
    CAST(NULLIF(o.order_purchase_timestamp, '') AS DATETIME) AS order_purchase_timestamp,
    CAST(NULLIF(o.order_delivered_customer_date, '') AS DATETIME) AS order_delivered_customer_date,
    CAST(NULLIF(o.order_estimated_delivery_date, '') AS DATETIME) AS order_estimated_delivery_date,

    /* Product information */
    oi.product_id,
    p.product_category_name,
    COALESCE(
        NULLIF(t.product_category_name_english, ''),
        NULLIF(p.product_category_name, ''),
        'Unknown'
    ) AS category_name,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,

    /* Seller information */
    oi.seller_id,
    s.seller_city,
    s.seller_state,

    /* Revenue and freight information */
    oi.price,
    oi.freight_value
FROM olist_order_items_dataset oi
INNER JOIN olist_orders_dataset o
    ON oi.order_id = o.order_id
LEFT JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id
LEFT JOIN olist_products_dataset p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
LEFT JOIN olist_sellers_dataset s
    ON oi.seller_id = s.seller_id;
    
select * from vw_product_summary
limit 10;

select category_name, count(*) as `Total items`
from vw_product_summary
group by category_name
order by `Total items` desc;

select category_name, count(*) as `Total items`
from vw_product_summary
where category_name = 'Unknown'
group by category_name
order by `Total items` desc;   

/* Business KPI Analysis */
SELECT COUNT(*) AS `Delivered Orders`,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(SUM(item_revenue), 2) AS `Total Revenue`,
    ROUND(SUM(item_revenue) / NULLIF(COUNT(*), 0), 2) AS `Average order value`,
    ROUND(AVG(total_freight), 2) AS average_freight_per_order,
    ROUND(AVG(avg_review_score), 2) AS average_review_score
FROM vw_order_summary
WHERE order_status = 'delivered';


CREATE OR REPLACE VIEW vw_order_summary_fixed AS
WITH item_summary AS (
    SELECT
        order_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT seller_id) AS unique_sellers,
        SUM(price) AS item_revenue,
        SUM(freight_value) AS total_freight
    FROM olist_order_items_dataset
    GROUP BY order_id
),
payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment,
        COUNT(*) AS payment_records,
        GROUP_CONCAT(DISTINCT payment_type ORDER BY payment_type SEPARATOR ',') AS payment_methods
    FROM olist_order_payments_dataset
    GROUP BY order_id
),
review_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS avg_review_score,
        COUNT(*) AS total_reviews
    FROM olist_order_reviews_dataset
    GROUP BY order_id
),
orders_cleaned AS (
    SELECT
        order_id,
        customer_id,
        order_status,
        STR_TO_DATE(NULLIF(TRIM(order_purchase_timestamp), ''), '%Y-%m-%d %H:%i:%s') AS order_purchase_timestamp,
        STR_TO_DATE(NULLIF(TRIM(order_approved_at), ''), '%Y-%m-%d %H:%i:%s') AS order_approved_at,
        STR_TO_DATE(NULLIF(TRIM(order_delivered_carrier_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_carrier_date,
        STR_TO_DATE(NULLIF(TRIM(order_delivered_customer_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_customer_date,
        STR_TO_DATE(NULLIF(TRIM(order_estimated_delivery_date), ''), '%Y-%m-%d %H:%i:%s') AS order_estimated_delivery_date
    FROM olist_orders_dataset
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    COALESCE(i.total_items, 0) AS total_items,
    COALESCE(i.unique_products, 0) AS unique_products,
    COALESCE(i.unique_sellers, 0) AS unique_sellers,
    COALESCE(i.item_revenue, 0) AS item_revenue,
    COALESCE(i.total_freight, 0) AS total_freight,
    COALESCE(i.item_revenue, 0) + COALESCE(i.total_freight, 0) AS order_value,
    p.total_payment,
    p.payment_records,
    p.payment_methods,
    r.avg_review_score,
    COALESCE(r.total_reviews, 0) AS total_reviews,
    CASE
        WHEN o.order_status <> 'delivered' THEN 'Not delivered'
        WHEN o.order_delivered_customer_date IS NULL
             OR o.order_estimated_delivery_date IS NULL THEN 'Delivery data missing'
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'On Time'
        ELSE 'Late'
    END AS delivery_status,
    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_purchase_timestamp IS NOT NULL
             AND o.order_delivered_customer_date >= o.order_purchase_timestamp
             AND (
                 o.order_delivered_carrier_date IS NULL
                 OR o.order_delivered_carrier_date >= o.order_purchase_timestamp
             )
             AND (
                 o.order_delivered_carrier_date IS NULL
                 OR o.order_delivered_customer_date >= o.order_delivered_carrier_date
             )
        THEN ROUND(
            TIMESTAMPDIFF(SECOND, o.order_purchase_timestamp, o.order_delivered_customer_date) / 86400.0,
            2
        )
        ELSE NULL
    END AS delivery_days
FROM orders_cleaned o
LEFT JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id
LEFT JOIN item_summary i
    ON o.order_id = i.order_id
LEFT JOIN payment_summary p
    ON o.order_id = p.order_id
LEFT JOIN review_summary r
    ON o.order_id = r.order_id;
    
select * from vw_order_summary_fixed;

WITH orders_cleaned AS (
    SELECT
        order_id,
        customer_id,
        order_status,
        STR_TO_DATE(NULLIF(TRIM(order_purchase_timestamp), ''), '%Y-%m-%d %H:%i:%s') AS order_purchase_timestamp,
        STR_TO_DATE(NULLIF(TRIM(order_approved_at), ''), '%Y-%m-%d %H:%i:%s') AS order_approved_at,
        STR_TO_DATE(NULLIF(TRIM(order_delivered_carrier_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_carrier_date,
        STR_TO_DATE(NULLIF(TRIM(order_delivered_customer_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_customer_date,
        STR_TO_DATE(NULLIF(TRIM(order_estimated_delivery_date), ''), '%Y-%m-%d %H:%i:%s') AS order_estimated_delivery_date
    FROM olist_orders_dataset
)
SELECT * FROM orders_cleaned LIMIT 10;

SELECT
    COUNT(*) AS total_rows,
    SUM(order_delivered_customer_date IS NOT NULL) AS non_null_delivered,
    SUM(order_estimated_delivery_date IS NOT NULL) AS non_null_estimated
FROM vw_order_summary;


