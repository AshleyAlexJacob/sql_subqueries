USE BikeStoresMini;
Go

SELECT AVG(list_price) AS AveragePrice
FROM production.products;

SELECT product_name, list_price
FROM production.products
WHERE list_price > 1790;  

SELECT product_id, product_name, list_price
FROM production.products
WHERE list_price > (
    SELECT AVG(list_price)
    FROM production.products
)
ORDER BY list_price DESC;

--  SELECT list_price
--     FROM production.products
--     WHERE brand_id=8

SELECT product_name, list_price
FROM production.products
WHERE list_price = (                       -- "=" expects ONE value
    SELECT list_price                      -- but brand 8 (Surly) has 4 products
    FROM production.products
    WHERE brand_id = 8
);

SELECT
    product_name,
    list_price
FROM production.products
WHERE category_id IN (
    SELECT category_id
    FROM production.categories
    WHERE category_name  IN ('Children Bicycles', 'Road Bikes')
)

SELECT
    customer_id,
    first_name,
    last_name
FROM sales.customers
WHERE customer_id NOT IN (                 -- NOT IN = "is it missing from this list?"
    SELECT customer_id                     -- every customer who has an order
    FROM sales.orders
)
ORDER BY customer_id;


SELECT
    staff_id,
    COUNT(*) AS order_count                -- how many orders each staff member took
FROM sales.orders
GROUP BY staff_id
ORDER BY staff_id;

SELECT
    CAST(AVG(order_count * 1.0) AS DECIMAL(10, 2)) AS avg_orders_per_staff  -- * 1.0 avoids whole-number maths
FROM (
    SELECT
        staff_id,
        COUNT(*) AS order_count            -- same query as Demo 5.3a
    FROM sales.orders
    GROUP BY staff_id
) AS staff_orders;   


SELECT
    o.order_id,
    o.order_date,
    (
        SELECT MAX(oi.list_price)          -- biggest item price ...
        FROM sales.order_items AS oi
        WHERE oi.order_id = o.order_id     -- ... in THIS order only (link to outer row)
    ) AS max_item_price
FROM sales.orders AS o
ORDER BY o.order_id;


SELECT
    p1.category_id,
    p1.product_name,
    p1.list_price
FROM production.products AS p1            -- p1 = the product we are checking
WHERE p1.list_price = (
    SELECT MAX(p2.list_price)              -- p2 = all products ...
    FROM production.products AS p2
    WHERE p2.category_id = p1.category_id  -- ... in the SAME category as p1
)
ORDER BY p1.category_id;


SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM sales.customers AS c
WHERE EXISTS (
    SELECT 1                               -- 1 = "we only care that a row exists"
    FROM sales.orders AS o
    WHERE o.customer_id = c.customer_id    -- an order for THIS customer ...
      AND YEAR(o.order_date) = 2017        -- ... placed in 2017
)
ORDER BY c.customer_id;


SELECT
    p.product_id,
    p.product_name
FROM production.products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM sales.order_items AS oi
    WHERE oi.product_id = p.product_id     -- any sale line for THIS product?
)
ORDER BY p.product_id;


SELECT
    b.brand_name,
    CAST(AVG(p.list_price) AS DECIMAL(10, 2)) AS avg_price   -- average price per brand
FROM production.products AS p
JOIN production.brands AS b
    ON p.brand_id = b.brand_id
WHERE b.brand_name IN ('Electra', 'Haro')  -- only two brands, so the list is short
GROUP BY b.brand_name;


SELECT
    product_name,
    list_price
FROM production.products
WHERE list_price > ANY (                   -- beat 449.99 OR 899.99 (at least one)
    SELECT AVG(p.list_price)
    FROM production.products AS p
    JOIN production.brands AS b
        ON p.brand_id = b.brand_id
    WHERE b.brand_name IN ('Electra', 'Haro')
    GROUP BY b.brand_name
)
ORDER BY list_price DESC;


SELECT
    product_name,
    list_price
FROM production.products
WHERE list_price > ALL (                   -- beat 449.99 AND 899.99 (both)
    SELECT AVG(p.list_price)
    FROM production.products AS p
    JOIN production.brands AS b
        ON p.brand_id = b.brand_id
    WHERE b.brand_name IN ('Electra', 'Haro')
    GROUP BY b.brand_name
)
ORDER BY list_price DESC;


SELECT
    c.category_name,
    top2.product_name,
    top2.list_price
FROM production.categories AS c            -- left side: 7 categories
CROSS APPLY (
    SELECT TOP (2)                         -- right side: runs once per category
        p.product_name,
        p.list_price
    FROM production.products AS p
    WHERE p.category_id = c.category_id    -- only products of THIS category
    ORDER BY p.list_price DESC             -- costliest first, so TOP 2 = the 2 costliest
) AS top2
ORDER BY c.category_id, top2.list_price DESC;


SELECT
    p.product_id,
    p.product_name,
    last_sale.order_id,
    last_sale.order_date
FROM production.products AS p              -- left side: products
OUTER APPLY (
    SELECT TOP (1)                         -- right side: newest order of THIS product
        o.order_id,
        o.order_date
    FROM sales.order_items AS oi
    JOIN sales.orders AS o
        ON oi.order_id = o.order_id
    WHERE oi.product_id = p.product_id
    ORDER BY o.order_date DESC             -- newest first
) AS last_sale
WHERE p.category_id = 3                    -- Cruisers only, to keep the result short
ORDER BY p.product_id;


SELECT
    customer_id,
    first_name,
    last_name
FROM sales.customers
WHERE customer_id IN (                             -- level 1: customers of those orders
    SELECT customer_id
    FROM sales.orders
    WHERE order_id IN (                            -- level 2: orders with those products
        SELECT order_id
        FROM sales.order_items
        WHERE product_id IN (                      -- level 3: products of that brand
            SELECT product_id
            FROM production.products
            WHERE brand_id = (                     -- level 4 (innermost): Trek's brand_id = 9
                SELECT brand_id
                FROM production.brands
                WHERE brand_name = 'Trek'
            )
        )
    )
)
ORDER BY customer_id;
