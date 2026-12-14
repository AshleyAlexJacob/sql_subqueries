USE BikeStoresMini;
GO

SELECT AVG(list_price) AS Average_price
FROM production.products;

SELECT product_name, list_price
FROM production.products
WHERE list_price> 1790
ORDER BY list_price DESC
;

-- Subquery

SELECT product_name, list_price
FROM production.products
WHERE list_price> (
SELECT AVG(list_price) AS Average_price
FROM production.products
)
ORDER BY list_price DESC
;


SELECT category_id
FROM production.categories
WHERE category_name IN ('Children Bicycles', 'Mountain Bikes');

-- GOAL: We want find the products top 2 products pricing wise in these categories



SELECT p.category_id, p.product_name , p.list_price as price
FROM production.products as p
WHERE p.category_id IN (
    SELECT c.category_id
FROM production.categories as c
WHERE c.category_name IN ('Children Bicycles', 'Mountain Bikes')
) ORDER BY list_price DESC;

SELECT
    p.category_id,
    MAX(p.list_price) AS max_price,
    AVG(p.list_price) AS avg_price,
    MIN(p.list_price) AS min_price,
    COUNT(*) AS total_products
FROM production.products AS p
WHERE p.category_id IN (
    SELECT c.category_id
    FROM production.categories AS c
    WHERE c.category_name IN (
        'Children Bicycles',
        'Mountain Bikes'
    )
)
GROUP BY p.category_id;


 SELECT manager_id
    FROM sales.staffs
    WHERE manager_id IS NOT NULL     

SELECT staff_id, first_name, last_name
FROM sales.staffs
WHERE staff_id  IN (
    SELECT manager_id
    FROM sales.staffs
    WHERE manager_id IS NOT NULL           -- throw away the NULL first
)
ORDER BY staff_id;




SELECT AVG(order_count) AS avg_orders_per_staff
FROM (
    SELECT
        staff_id,
        COUNT(order_id) AS order_count
    FROM sales.orders
    GROUP BY staff_id
) AS staff_orders;


-- Max Item price per order

SELECT o.order_id, o.customer_id, o.order_status,
(
    SELECT MAX(oi.list_price)
FROM sales.order_items as oi
WHERE oi.order_id = o.order_id
) as max_price_item,

(
    SELECT MIN (oi2.list_price)
    FROM sales.order_items as oi2
    WHERE oi2.order_id = o.order_id
) as min_price_item
FROM sales.orders as o
ORDER BY order_id;


-- SELECT MAX(oi.list_price)
-- FROM sales.order_items as oi
-- -- WHERE oi.order_id;

-- costliest bike in each category

SELECT TOP 2 p1.category_id,p1.product_name, p1.list_price as price
FROM production.products as p1
WHERE p1.list_price = (

    SELECT MAX(list_price)
    FROM production.products as p2
    WHERE p2.category_id = p1.category_id
)
ORDER BY p1.category_id DESC