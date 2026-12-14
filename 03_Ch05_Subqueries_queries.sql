/* =====================================================================
   Chapter 5: Subqueries  -  SMIT MCDE, Book Part 1 ("The Data Foundry")
   ---------------------------------------------------------------------
   Database : BikeStoresMini  (run 01_BikeStoresMini_setup.sql first)
   How to use:
     * Select ONE query with the mouse, then press F5 to run only that one.
     * Under every query you will see "Expected output". Your result must match.
   Sections:
     PART A  - Class demos      (5.1 to 5.11, follow along with the teacher)
     PART B  - Lab exercises    (Ex 5.1 to Ex 5.7, try them yourself first)
     PART C  - Solutions        (instructor only, do not share before the lab)
   Analogy for the whole chapter:
     A shopkeeper asks his helper: "Which bikes cost more than our average bike?"
     The helper first works out the average (small question),
     then uses that number to answer the big question.
     A subquery is a question inside a question.
   ===================================================================== */

USE BikeStoresMini;   -- make sure we are in the right database
GO


/* =====================================================================
   PART A - CLASS DEMOS
   ===================================================================== */

/* ---------------------------------------------------------------------
   5.1  SUBQUERY ARCHITECTURE
   A subquery is a SELECT inside ( brackets ) inside another statement.
   The INNER query runs first. The OUTER query uses its answer.
   Three places a subquery can live:
     * WHERE   -> a filter         (compare with one value or a list)
     * FROM    -> a derived table  (a temporary table made on the fly)
     * SELECT  -> an extra column  (one value per row)
   --------------------------------------------------------------------- */

-- Demo 5.1a: Step 1 - ask the small question on its own
SELECT AVG(list_price) AS avg_price        -- the average price of all bikes
FROM production.products;
-- Expected output:
-- avg_price
-- 1740.830800
-- (SQL Server shows 6 decimals for AVG of a DECIMAL column. 1740.83 is the same number.)

-- Demo 5.1b: Step 2 - we could copy 1740.83 by hand into the big question...
SELECT product_name, list_price
FROM production.products
WHERE list_price > 1740.83;                -- hard-coded number: breaks when prices change
-- Expected output: the same 7 rows as Demo 5.2a below.
-- Problem: tomorrow a new bike is added and the average changes. Our number is now wrong.
-- Fix: let SQL work out the number every time -> a subquery (next demo).


/* ---------------------------------------------------------------------
   5.2  SUBQUERY IN WHERE
   Scalar subquery = returns exactly ONE value (one row, one column).
   IN subquery     = returns a LIST of values (many rows, one column).
   --------------------------------------------------------------------- */

-- Demo 5.2a: Products priced above the average (scalar subquery)
SELECT
    product_id,
    product_name,
    list_price
FROM production.products
WHERE list_price > (                       -- outer query compares with ONE number
    SELECT AVG(list_price)                 -- inner query: runs first, gives 1740.83
    FROM production.products
)
ORDER BY list_price DESC;                  -- costliest first
-- Expected output (7 rows):
-- product_id   product_name                             list_price
-- 19           Trek Domane SLR 9 Disc - 2018            11999.99
-- 25           Trek Powerfly 8 FS Plus - 2017           4999.99
-- 7            Trek Slash 8 27.5 - 2016                 3999.99
-- 9            Trek Conduit+ - 2016                     2999.99
-- 4            Trek Fuel EX 8 29 - 2016                 2899.99
-- 20           Trek Emonda SL 6 - 2018                  2499.99
-- 8            Trek Remedy 29 Carbon Frameset - 2016    1799.99


-- Demo 5.2b: The ONE-ROW rule (this FAILS on purpose)
SELECT product_name, list_price
FROM production.products
WHERE list_price = (                       -- "=" expects ONE value
    SELECT list_price                      -- but brand 8 (Surly) has 4 products
    FROM production.products
    WHERE brand_id = 8
);
-- Error you will see:
-- Msg 512: Subquery returned more than 1 value. This is not permitted when the
--          subquery follows =, !=, <, <= , >, >= or when the subquery is used as an expression.
-- Fix: use IN (for a list) instead of =, or make the inner query return one value (MAX, AVG...).


-- Demo 5.2c: Products in two named categories (IN subquery)
SELECT
    product_name,
    list_price
FROM production.products
WHERE category_id IN (                     -- IN = "is it in this list?"
    SELECT category_id                     -- inner query gives the list (1, 7)
    FROM production.categories
    WHERE category_name IN ('Children Bicycles', 'Road Bikes')
)
ORDER BY list_price DESC;
-- Expected output (5 rows):
-- product_name                                list_price
-- Trek Domane SLR 9 Disc - 2018               11999.99
-- Trek Emonda SL 6 - 2018                     2499.99
-- Trek Precaliber 24 21-speed Boy's - 2017    349.99
-- Haro Downtown 16 - 2017                     329.99
-- Strider Classic 12 Balance Bike - 2018      89.99
-- Try it: run only the inner SELECT. You get 2 rows: 1 and 7.


-- Demo 5.2d: Customers who never ordered (NOT IN subquery)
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
-- Expected output (16 rows):
-- customer_id   first_name   last_name
-- 6             Lyndsey      Bean
-- 8             Jacquline    Duncan
-- 10            Pamelia      Newman
-- 15            Linnie       Branch
-- 17            Caren        Stephens
-- 18            Georgetta    Hardin
-- 19            Lizzette     Stein
-- 21            Tobie        Little
-- 22            Adelle       Larsen
-- 23            Kaylee       English
-- 25            Regenia      Vaughan
-- 26            Theo         Reese
-- 27            Santos       Valencia
-- 28            Jeanice      Frost
-- 29            Syreeta      Hendricks
-- 30            Jamaal       Morrison
-- Check: 31 customers - 15 customers with orders = 16.


-- Demo 5.2e: The NOT IN + NULL trap (tiny test, no tables needed)
SELECT 'found' AS result WHERE 3 NOT IN (1, 2);         -- list has no NULL
-- Expected output:
-- result
-- found

SELECT 'found' AS result WHERE 3 NOT IN (1, 2, NULL);   -- list has a NULL
-- Expected output:
-- result
-- (no rows!)
-- Why? SQL asks "is 3 different from NULL?". NULL means "unknown".
-- The answer is "unknown", not "yes". So NOT IN gives NO rows at all.
-- It does not fail. It is SILENTLY wrong. You will meet this again in Ex 5.3.
-- Rule: if the inner column can hold NULL, use NOT EXISTS (Demo 5.6b) instead.


/* ---------------------------------------------------------------------
   5.3  DERIVED TABLE (subquery in FROM)
   The inner query builds a small temporary table. The outer query reads it.
   Rule: a derived table MUST have a name (alias) after the bracket.
   --------------------------------------------------------------------- */

-- Demo 5.3a: Step 1 - orders per staff member (run this alone first)
SELECT
    staff_id,
    COUNT(*) AS order_count                -- how many orders each staff member took
FROM sales.orders
GROUP BY staff_id
ORDER BY staff_id;
-- Expected output (6 rows):
-- staff_id   order_count
-- 2          3
-- 3          2
-- 6          3
-- 7          4
-- 8          2
-- 9          2


-- Demo 5.3b: Step 2 - average of those counts (derived table)
SELECT
    CAST(AVG(order_count * 1.0) AS DECIMAL(10, 2)) AS avg_orders_per_staff  -- * 1.0 avoids whole-number maths
FROM (
    SELECT
        staff_id,
        COUNT(*) AS order_count            -- same query as Demo 5.3a
    FROM sales.orders
    GROUP BY staff_id
) AS staff_orders;                         -- the alias is REQUIRED
-- Expected output:
-- avg_orders_per_staff
-- 2.67
-- Check by hand: 16 orders / 6 staff = 2.67.

-- Try this: remove "* 1.0". You get 2, not 2.67.
-- COUNT gives whole numbers (INT). AVG of INT in SQL Server drops the decimals.
-- Try this too: remove "AS staff_orders". You get an error:
-- Msg 102: Incorrect syntax near ';'.   (SQL Server needs a name for the temporary table)


/* ---------------------------------------------------------------------
   5.4  SUBQUERY IN SELECT
   The subquery makes one extra column. It runs once for EVERY outer row.
   It uses a column from the outer row (o.order_id), so it is CORRELATED.
   --------------------------------------------------------------------- */

-- Demo 5.4: Each order with its most expensive item price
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
-- Expected output (16 rows):
-- order_id   order_date   max_item_price
-- 1          2016-01-01   2499.99
-- 2          2016-01-01   2499.99
-- 3          2016-01-02   999.99
-- 4          2016-01-03   749.99
-- 5          2017-02-14   2899.99
-- 6          2017-06-20   549.99
-- 7          2017-09-09   11999.99
-- 8          2018-01-15   4999.99
-- 9          2018-02-03   379.99
-- 10         2018-03-28   3999.99
-- 11         2018-03-31   529.99
-- 12         2018-04-10   2999.99
-- 13         2018-04-15   1469.99
-- 14         2018-04-16   1320.99
-- 15         2018-04-17   250.99
-- 16         2018-04-18   1680.99


/* ---------------------------------------------------------------------
   5.5  CORRELATED SUBQUERY
   Non-correlated: inner query runs ONCE (it does not need the outer row).
   Correlated:     inner query runs once PER OUTER ROW (it uses the outer row).
   Like a teacher checking each student against HIS OWN class average,
   not against the whole school average.
   --------------------------------------------------------------------- */

-- Demo 5.5: The most expensive product in each category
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
-- Expected output (7 rows, one per category):
-- category_id   product_name                                list_price
-- 1             Trek Precaliber 24 21-speed Boy's - 2017    349.99
-- 2             Electra Townie Original 7D EQ - 2016        599.99
-- 3             Electra Townie Original 21D - 2016          549.99
-- 4             Surly Straggler 650b - 2016                 1680.99
-- 5             Trek Powerfly 8 FS Plus - 2017              4999.99
-- 6             Trek Slash 8 27.5 - 2016                    3999.99
-- 7             Trek Domane SLR 9 Disc - 2018               11999.99
-- Cost: the inner query runs 25 times (once per product). Fine here.
-- On millions of rows this is slow. Then use a derived table + JOIN instead.


/* ---------------------------------------------------------------------
   5.6  EXISTS
   EXISTS asks only "is there at least ONE matching row?"  -> yes / no.
   It stops looking as soon as it finds one.
   We write SELECT 1 because the columns do not matter, only "found or not".
   --------------------------------------------------------------------- */

-- Demo 5.6a: Customers with at least one order in 2017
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
-- Expected output (3 rows):
-- customer_id   first_name   last_name
-- 4             Daryl        Spence
-- 7             Latasha      Hays
-- 13            Lashawn      Ortiz


-- Demo 5.6b: Products that were never sold (NOT EXISTS)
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
-- Expected output (3 rows):
-- product_id   product_name
-- 6            Surly Ice Cream Truck Frameset - 2016
-- 14           Electra Girl's Hawaii 1 (16-inch) - 2015/2016
-- 17           Pure Cycles Vine 8-Speed - 2016
-- NOT EXISTS is safe with NULLs. NOT IN is not (remember Demo 5.2e).


/* ---------------------------------------------------------------------
   5.7  ANY
   > ANY (list)  = bigger than AT LEAST ONE value in the list
                 = bigger than the SMALLEST value.  (an easy bar)
   --------------------------------------------------------------------- */

-- Demo 5.7a: First, look at the list we will compare with
SELECT
    b.brand_name,
    CAST(AVG(p.list_price) AS DECIMAL(10, 2)) AS avg_price   -- average price per brand
FROM production.products AS p
JOIN production.brands AS b
    ON p.brand_id = b.brand_id
WHERE b.brand_name IN ('Electra', 'Haro')  -- only two brands, so the list is short
GROUP BY b.brand_name;
-- Expected output (2 rows):
-- brand_name   avg_price
-- Electra      449.99
-- Haro         899.99


-- Demo 5.7b: Products priced above ANY of those two averages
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
-- Expected output (17 rows):
-- product_name                             list_price
-- Trek Domane SLR 9 Disc - 2018            11999.99
-- Trek Powerfly 8 FS Plus - 2017           4999.99
-- Trek Slash 8 27.5 - 2016                 3999.99
-- Trek Conduit+ - 2016                     2999.99
-- Trek Fuel EX 8 29 - 2016                 2899.99
-- Trek Emonda SL 6 - 2018                  2499.99
-- Trek Remedy 29 Carbon Frameset - 2016    1799.99
-- Surly Straggler 650b - 2016              1680.99
-- Surly Straggler - 2016                   1549.00
-- Haro Shift R3 - 2017                     1469.99
-- Heller Shagamaw Frame - 2016             1320.99
-- Surly Wednesday Frameset - 2016          999.99
-- Ritchey Timberwolf Frameset - 2016       749.99
-- Electra Townie Original 7D EQ - 2016     599.99
-- Electra Townie Original 21D - 2016       549.99
-- Electra Moto 1 - 2016                    529.99
-- Surly Ice Cream Truck Frameset - 2016    469.99
-- Logic: every price above 449.99 (the smaller average) passes.


/* ---------------------------------------------------------------------
   5.8  ALL
   > ALL (list)  = bigger than EVERY value in the list
                 = bigger than the BIGGEST value.  (a high bar)
   --------------------------------------------------------------------- */

-- Demo 5.8: Same list, but now the product must beat ALL averages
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
-- Expected output (12 rows):
-- product_name                             list_price
-- Trek Domane SLR 9 Disc - 2018            11999.99
-- Trek Powerfly 8 FS Plus - 2017           4999.99
-- Trek Slash 8 27.5 - 2016                 3999.99
-- Trek Conduit+ - 2016                     2999.99
-- Trek Fuel EX 8 29 - 2016                 2899.99
-- Trek Emonda SL 6 - 2018                  2499.99
-- Trek Remedy 29 Carbon Frameset - 2016    1799.99
-- Surly Straggler 650b - 2016              1680.99
-- Surly Straggler - 2016                   1549.00
-- Haro Shift R3 - 2017                     1469.99
-- Heller Shagamaw Frame - 2016             1320.99
-- Surly Wednesday Frameset - 2016          999.99
-- Logic: every price above 899.99 (the bigger average) passes.
-- 5 products (749.99 down to 469.99) passed ANY but fail ALL.
--
-- Cheat sheet:
--   = ANY   is the same as  IN
--   <> ALL  is the same as  NOT IN   (and has the same NULL trap)
--   > ANY   means  > the smallest value
--   > ALL   means  > the biggest value


/* ---------------------------------------------------------------------
   5.9  CROSS APPLY   (SQL Server only)
   For EACH row on the left, run a small query on the right.
   Keep only left rows that got at least one result (like INNER JOIN).
   Perfect for "top N per group", which a plain JOIN cannot do.
   --------------------------------------------------------------------- */

-- Demo 5.9: The 2 most expensive products in each category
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
-- Expected output (14 rows = 7 categories x 2):
-- category_name         product_name                                list_price
-- Children Bicycles     Trek Precaliber 24 21-speed Boy's - 2017    349.99
-- Children Bicycles     Haro Downtown 16 - 2017                     329.99
-- Comfort Bicycles      Electra Townie Original 7D EQ - 2016        599.99
-- Comfort Bicycles      Sun Bicycles Revolutions 24 - 2017          250.99
-- Cruisers Bicycles     Electra Townie Original 21D - 2016          549.99
-- Cruisers Bicycles     Electra Moto 1 - 2016                       529.99
-- Cyclocross Bicycles   Surly Straggler 650b - 2016                 1680.99
-- Cyclocross Bicycles   Surly Straggler - 2016                      1549.00
-- Electric Bikes        Trek Powerfly 8 FS Plus - 2017              4999.99
-- Electric Bikes        Trek Conduit+ - 2016                        2999.99
-- Mountain Bikes        Trek Slash 8 27.5 - 2016                    3999.99
-- Mountain Bikes        Trek Fuel EX 8 29 - 2016                    2899.99
-- Road Bikes            Trek Domane SLR 9 Disc - 2018               11999.99
-- Road Bikes            Trek Emonda SL 6 - 2018                     2499.99


/* ---------------------------------------------------------------------
   5.10  OUTER APPLY   (SQL Server only)
   Same as CROSS APPLY, but KEEPS left rows with no result (like LEFT JOIN).
   The missing columns show NULL.
   --------------------------------------------------------------------- */

-- Demo 5.10: Last sale of each Cruiser bike (category 3), keep bikes never sold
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
-- Expected output (5 rows):
-- product_id   product_name                                    order_id   order_date
-- 12           Electra Townie Original 21D - 2016              6          2017-06-20
-- 13           Electra Cruiser 1 (24-Inch) - 2016              8          2018-01-15
-- 14           Electra Girl's Hawaii 1 (16-inch) - 2015/2016   NULL       NULL
-- 15           Electra Moto 1 - 2016                           11         2018-03-31
-- 17           Pure Cycles Vine 8-Speed - 2016                 NULL       NULL
-- Try it: change OUTER APPLY to CROSS APPLY. You get 3 rows. Bikes 14 and 17 disappear.
--
--   INNER JOIN   -> match rows, drop non-matches
--   CROSS APPLY  -> run a query per left row, drop rows with no result
--   OUTER APPLY  -> run a query per left row, KEEP rows with no result (NULLs)


/* ---------------------------------------------------------------------
   5.11  NESTING SUBQUERIES
   A subquery can hold another subquery (SQL Server allows up to 32 levels).
   Read and run from the INSIDE out.
   --------------------------------------------------------------------- */

-- Demo 5.11: Customers who bought at least one Trek bike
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
-- Expected output (8 rows):
-- customer_id   first_name   last_name
-- 1             Debra        Burks
-- 2             Kasha        Todd
-- 4             Daryl        Spence
-- 5             Charolette   Rice
-- 9             Genoveva     Baldwin
-- 13            Lashawn      Ortiz
-- 14            Garry        Espinoza
-- 16            Emmitt       Sanchez
-- Tip: select only the innermost SELECT and press F5 (you get 9).
--      Then select one level bigger and run again. Grow it step by step.


/* =====================================================================
   PART B - LAB EXERCISES  (write your query under each TODO)
   ===================================================================== */

-- Ex 5.1: Show products that cost more than the average price of THEIR OWN brand.
--         Columns: product_name, brand_id, list_price.
--         Sort by brand_id, then list_price highest first.
-- TODO:

-- Expected output (9 rows):
-- product_name                             brand_id   list_price
-- Electra Townie Original 7D EQ - 2016     1          599.99
-- Electra Townie Original 21D - 2016       1          549.99
-- Electra Moto 1 - 2016                    1          529.99
-- Haro Shift R3 - 2017                     2          1469.99
-- Surly Straggler 650b - 2016              8          1680.99
-- Surly Straggler - 2016                   8          1549.00
-- Trek Domane SLR 9 Disc - 2018            9          11999.99
-- Trek Powerfly 8 FS Plus - 2017           9          4999.99
-- Trek Slash 8 27.5 - 2016                 9          3999.99


-- Ex 5.2: Show all orders placed by customers who live in CA or TX. Use IN.
--         Columns: order_id, customer_id, order_date. Sort by order_id.
-- TODO:

-- Expected output (9 rows):
-- order_id   customer_id   order_date
-- 2          2             2016-01-01
-- 3          3             2016-01-02
-- 4          12            2016-01-03
-- 7          13            2017-09-09
-- 8          5             2018-01-15
-- 10         14            2018-03-28
-- 13         20            2018-04-15
-- 14         31            2018-04-16
-- 16         24            2018-04-18


-- Ex 5.3: DEBUG. We want staff who manage NOBODY. This query returns 0 rows. Why?
/*
SELECT staff_id, first_name, last_name
FROM sales.staffs
WHERE staff_id NOT IN (SELECT manager_id FROM sales.staffs);
*/
-- Hint: run only the inner SELECT. Look at the first row.
-- (a) In one sentence, explain why the result is empty.
-- (b) Write a fixed query that works.
-- Expected output of the fixed query (3 rows):
-- staff_id   first_name   last_name
-- 3          Genna        Serrano
-- 7          Venita       Daniel
-- 9          Layla        Terrell


-- Ex 5.4: Using a derived table, find the average number of item lines per order.
--         (Step 1: count lines per order. Step 2: average those counts.)
--         Show it with 2 decimals.
-- TODO:

-- Expected output:
-- avg_items_per_order
-- 1.44
-- Check by hand: 23 item lines / 16 orders = 1.44.
-- Got 1? Look at Demo 5.3b again.


-- Ex 5.5: Rewrite Demo 5.6a (customers with an order in 2017) using IN instead of EXISTS.
--         Then answer in a comment: which one is safer if the inner column has NULLs, and why?
-- TODO:

-- Expected output (3 rows, same as Demo 5.6a):
-- customer_id   first_name   last_name
-- 4             Daryl        Spence
-- 7             Latasha      Hays
-- 13            Lashawn      Ortiz


-- Ex 5.6: Using CROSS APPLY, show each customer's 3 most recent orders.
--         Columns: customer_id, first_name, order_id, order_date.
--         Sort by customer_id, then newest order first.
-- TODO:

-- Expected output (16 rows):
-- customer_id   first_name   order_id   order_date
-- 1             Debra        11         2018-03-31
-- 1             Debra        1          2016-01-01
-- 2             Kasha        2          2016-01-01
-- 3             Tameka       3          2016-01-02
-- 4             Daryl        5          2017-02-14
-- 5             Charolette   8          2018-01-15
-- 7             Latasha      6          2017-06-20
-- 9             Genoveva     9          2018-02-03
-- 11            Deshawn      15         2018-04-17
-- 12            Robby        4          2016-01-03
-- 13            Lashawn      7          2017-09-09
-- 14            Garry        10         2018-03-28
-- 16            Emmitt       12         2018-04-10
-- 20            Aleta        13         2018-04-15
-- 24            Corene       16         2018-04-18
-- 31            Marvin       14         2018-04-16
-- Why only 16 rows? Debra has 2 orders, others have 1, and 16 customers have none.
-- CROSS APPLY drops customers with no orders.


-- Ex 5.7 (Think about it): Write 2-3 lines as a comment for each:
--   (a) When would you use IN?
--   (b) When would you use > ANY?
--   (c) When would you use > ALL?
--   Give one bike-shop example for each.
-- TODO:


/* =====================================================================
   PART C - SOLUTIONS  (instructor only)
   ===================================================================== */

-- Solution Ex 5.1  (correlated subquery: compare with own brand's average)
SELECT
    p1.product_name,
    p1.brand_id,
    p1.list_price
FROM production.products AS p1
WHERE p1.list_price > (
    SELECT AVG(p2.list_price)
    FROM production.products AS p2
    WHERE p2.brand_id = p1.brand_id        -- same brand as the outer product
)
ORDER BY p1.brand_id, p1.list_price DESC;

-- Solution Ex 5.2
SELECT
    order_id,
    customer_id,
    order_date
FROM sales.orders
WHERE customer_id IN (
    SELECT customer_id
    FROM sales.customers
    WHERE state IN ('CA', 'TX')
)
ORDER BY order_id;

-- Solution Ex 5.3
-- (a) Staff 1 (Fabiola) has no manager, so manager_id is NULL. The list has a NULL,
--     and NOT IN with a NULL in the list returns no rows.
-- (b) Fix 1 (preferred): NOT EXISTS
SELECT
    s.staff_id,
    s.first_name,
    s.last_name
FROM sales.staffs AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM sales.staffs AS m
    WHERE m.manager_id = s.staff_id        -- does anyone report to this person?
)
ORDER BY s.staff_id;
-- (b) Fix 2 (also accepted): remove the NULLs from the list
SELECT staff_id, first_name, last_name
FROM sales.staffs
WHERE staff_id NOT IN (
    SELECT manager_id
    FROM sales.staffs
    WHERE manager_id IS NOT NULL           -- throw away the NULL first
)
ORDER BY staff_id;

-- Solution Ex 5.4
SELECT
    CAST(AVG(item_count * 1.0) AS DECIMAL(10, 2)) AS avg_items_per_order
FROM (
    SELECT
        order_id,
        COUNT(*) AS item_count             -- item lines in each order
    FROM sales.order_items
    GROUP BY order_id
) AS order_sizes;

-- Solution Ex 5.5
SELECT
    customer_id,
    first_name,
    last_name
FROM sales.customers
WHERE customer_id IN (
    SELECT customer_id
    FROM sales.orders
    WHERE YEAR(order_date) = 2017
)
ORDER BY customer_id;
-- Safety: for IN, both give the same answer. The danger is NOT IN vs NOT EXISTS.
-- If the inner column has a NULL, NOT IN returns no rows. NOT EXISTS still works.
-- So EXISTS / NOT EXISTS is the safer habit.

-- Solution Ex 5.6
SELECT
    c.customer_id,
    c.first_name,
    recent.order_id,
    recent.order_date
FROM sales.customers AS c
CROSS APPLY (
    SELECT TOP (3)
        o.order_id,
        o.order_date
    FROM sales.orders AS o
    WHERE o.customer_id = c.customer_id
    ORDER BY o.order_date DESC
) AS recent
ORDER BY c.customer_id, recent.order_date DESC;

-- Solution Ex 5.7 (sample answers)
-- (a) IN: match against a list. "Products in the Road or Children categories."
-- (b) > ANY: beat at least one value (beat the smallest).
--     "Bikes costlier than at least one brand's average price."
-- (c) > ALL: beat every value (beat the biggest).
--     "Bikes costlier than every brand's average price."
