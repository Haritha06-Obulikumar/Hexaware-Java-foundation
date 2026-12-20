
-- ============================================================
-- SET 1: RETAIL SALES REPORTING
-- ============================================================


-- ============================================================
-- TASK 1: CREATE DATABASE AND NORMALIZE TABLES
-- ============================================================

-- Normalization:
-- 1NF: Store atomic values in each column.
-- 2NF: Separate customer, product and order information.
-- 3NF: Store customer and product details separately
--      to avoid transitive dependencies.
--
-- Final tables:
-- customers, products, orders, order_items, payments.


-- Create database

DROP DATABASE IF EXISTS retail_sales_db;

CREATE DATABASE retail_sales_db;

USE retail_sales_db;


-- ------------------------------------------------------------
-- CREATE CUSTOMERS TABLE
-- ------------------------------------------------------------

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    city VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE
);


-- ------------------------------------------------------------
-- CREATE PRODUCTS TABLE
-- ------------------------------------------------------------

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    price DECIMAL(10,2) NOT NULL,

    CHECK (price >= 0)
);


-- ------------------------------------------------------------
-- CREATE ORDERS TABLE
-- ------------------------------------------------------------

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,

    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
);


-- ------------------------------------------------------------
-- CREATE ORDER_ITEMS TABLE
-- ------------------------------------------------------------

CREATE TABLE order_items (
    item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    CHECK (quantity > 0),
    CHECK (unit_price >= 0),

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
    REFERENCES products(product_id)
);


-- ------------------------------------------------------------
-- CREATE PAYMENTS TABLE
-- ------------------------------------------------------------

CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL UNIQUE,
    payment_amount DECIMAL(10,2),
    payment_date DATE,

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id),

    CHECK (payment_amount IS NULL OR payment_amount >= 0)
);


-- ============================================================
-- TASK 2: INSERT SAMPLE DATA
-- ============================================================


-- 2.1 INSERT CUSTOMERS

INSERT INTO customers
(first_name, last_name, city, email)
VALUES
('Alice', 'John', 'Chennai', 'alice@gmail.com'),
('Bala', 'Kumar', 'Chennai', 'bala@gmail.com'),
('Chitra', 'Devi', 'Coimbatore', 'chitra@gmail.com'),
('David', 'Raj', 'Salem', 'david@gmail.com'),
('Esha', 'Priya', 'Madurai', 'esha@gmail.com'),
('Farhan', 'Ali', 'Trichy', 'farhan@gmail.com');


-- 2.2 INSERT PRODUCTS

INSERT INTO products
(product_name, category, price)
VALUES
('Laptop', 'Electronics', 50000),
('Mouse', 'Electronics', 500),
('Chair', 'Furniture', 3000),
('Desk', 'Furniture', 8000),
('Bottle', 'Accessories', 500),
('Notebook', 'Stationery', 50);


-- 2.3 INSERT ORDERS

INSERT INTO orders
(order_id, customer_id, order_date)
VALUES
(101, 1, '2026-01-05'),
(102, 1, '2026-01-20'),
(103, 1, '2026-02-03'),
(104, 1, '2026-02-15'),
(105, 2, '2026-02-20'),
(106, 3, '2026-03-01'),
(107, 4, '2026-03-01'),
(108, 5, '2026-03-02');


-- 2.4 INSERT ORDER ITEMS

INSERT INTO order_items
(order_id, product_id, quantity, unit_price)
VALUES
(101, 1, 1, 50000),
(101, 2, 2, 500),
(102, 3, 2, 3000),
(102, 5, 1, 500),
(103, 1, 1, 48000),
(104, 6, 10, 50),
(105, 4, 1, 8000),
(105, 3, 1, 3000),
(106, 1, 1, 52000),
(106, 2, 1, 600),
(107, 3, 1, 3200),
(107, 5, 2, 450),
(108, 6, 5, 60),
(108, 5, 1, 500);


-- 2.5 INSERT PAYMENT RECORDS

INSERT INTO payments
(order_id, payment_amount, payment_date)
VALUES
(101, 51000, '2026-01-05'),
(102, 6500, '2026-01-20'),
(104, NULL, NULL),
(105, 11000, '2026-02-20'),
(106, 52600, '2026-03-01'),
(107, 4100, '2026-03-01'),
(108, 800, '2026-03-02');


-- ============================================================
-- TASK 3: WRITE EIGHT SQL REPORTING QUERIES
-- ============================================================


-- ------------------------------------------------------------
-- QUERY 1: TOP 5 PRODUCTS BY REVENUE
-- ------------------------------------------------------------

SELECT
    p.product_name,
    p.category,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM products p
JOIN order_items oi
ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY total_revenue DESC
LIMIT 5;


-- ------------------------------------------------------------
-- QUERY 2: MONTH-WISE SALES REPORT
-- ------------------------------------------------------------

SELECT
    DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
    SUM(oi.quantity * oi.unit_price) AS monthly_sales,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS rounded_sales,
    DATEDIFF(CURDATE(), MAX(o.order_date))
        AS days_since_latest_order
FROM orders o
JOIN order_items oi
ON o.order_id = oi.order_id
GROUP BY DATE_FORMAT(o.order_date, '%Y-%m')
ORDER BY sales_month;


-- ------------------------------------------------------------
-- QUERY 3: CUSTOMERS WITH MORE THAN THREE ORDERS
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o
ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(o.order_id) > 3;


-- ------------------------------------------------------------
-- QUERY 4: AVERAGE BASKET VALUE PER CITY
-- ------------------------------------------------------------

SELECT
    city,
    ROUND(AVG(order_total), 2) AS average_basket_value
FROM (
    SELECT
        c.city,
        o.order_id,
        SUM(oi.quantity * oi.unit_price) AS order_total
    FROM customers c
    JOIN orders o
    ON c.customer_id = o.customer_id
    JOIN order_items oi
    ON o.order_id = oi.order_id
    GROUP BY c.city, o.order_id
) AS city_orders
GROUP BY city
ORDER BY average_basket_value DESC;


-- ------------------------------------------------------------
-- QUERY 5: ORDERS WITHOUT PAYMENT USING LEFT JOIN
-- ------------------------------------------------------------

SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name,
    p.payment_id
FROM orders o
JOIN customers c
ON o.customer_id = c.customer_id
LEFT JOIN payments p
ON o.order_id = p.order_id
WHERE p.payment_id IS NULL;


-- ------------------------------------------------------------
-- QUERY 6: CUSTOMERS WITH NO ORDERS
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    UPPER(CONCAT(c.first_name, ' ', c.last_name))
        AS customer_name,
    c.city
FROM customers c
LEFT JOIN orders o
ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;


-- ------------------------------------------------------------
-- QUERY 7: PRODUCT CATEGORY REVENUE SHARE
-- ------------------------------------------------------------

SELECT
    p.category,
    SUM(oi.quantity * oi.unit_price) AS category_revenue,

    ROUND(
        SUM(oi.quantity * oi.unit_price) * 100.0 /
        (SELECT SUM(quantity * unit_price)
         FROM order_items),
        2
    ) AS revenue_percentage

FROM products p
JOIN order_items oi
ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;


-- ------------------------------------------------------------
-- QUERY 8: DAY WITH THE HIGHEST SALES
-- ------------------------------------------------------------

SELECT
    o.order_date,
    DATE_FORMAT(o.order_date, '%W') AS day_name,
    SUM(oi.quantity * oi.unit_price) AS total_sales
FROM orders o
JOIN order_items oi
ON o.order_id = oi.order_id
GROUP BY o.order_date
ORDER BY total_sales DESC
LIMIT 1;


-- ============================================================
-- TASK 4: STRING, DATE AND MATHEMATICAL FUNCTIONS
-- ============================================================

-- Demonstrate UPPER(), CONCAT(), DATE_FORMAT(),
-- DATEDIFF() and ROUND().

SELECT
    c.customer_id,

    UPPER(c.first_name) AS uppercase_name,

    CONCAT(c.first_name, ' ', c.last_name)
        AS full_customer_name,

    o.order_id,

    DATE_FORMAT(o.order_date, '%d-%m-%Y')
        AS formatted_order_date,

    DATEDIFF(CURDATE(), o.order_date)
        AS days_since_order,

    ROUND(SUM(oi.quantity * oi.unit_price), 2)
        AS total_order_amount

FROM customers c

JOIN orders o
ON c.customer_id = o.customer_id

JOIN order_items oi
ON o.order_id = oi.order_id

GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    o.order_id,
    o.order_date

ORDER BY o.order_date;


-- ============================================================
-- TASK 5: DEMONSTRATE NULL BEHAVIOUR
-- ============================================================

-- COUNT(*) counts all rows.
-- COUNT(payment_id) counts non-NULL payment IDs.
-- COUNT(payment_amount) ignores NULL payment amounts.
-- SUM() ignores NULL values.
-- AVG() ignores NULL values.


SELECT
    COUNT(*) AS total_order_rows,

    COUNT(p.payment_id) AS orders_with_payment_record,

    COUNT(p.payment_amount) AS non_null_payment_amounts,

    SUM(p.payment_amount) AS total_payment_amount,

    AVG(p.payment_amount) AS average_payment_amount

FROM orders o

LEFT JOIN payments p
ON o.order_id = p.order_id;


-- Additional NULL demonstration

SELECT
    order_id,
    payment_amount,
    IFNULL(payment_amount, 0) AS payment_amount_with_zero
FROM payments;


-- ============================================================
-- TASK 6: DIFFERENCE BETWEEN WHERE AND HAVING
-- ============================================================

-- WHERE filters individual rows before grouping.
-- HAVING filters grouped results after GROUP BY.


-- Example using WHERE

SELECT
    customer_id,
    COUNT(order_id) AS total_orders
FROM orders
WHERE order_date >= '2026-01-01'
GROUP BY customer_id;


-- Example using HAVING

SELECT
    customer_id,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY customer_id
HAVING COUNT(order_id) > 3;


-- ============================================================
-- TASK 7: EXPECTED OUTPUT VERIFICATION
-- ============================================================

-- Display all customers

SELECT * FROM customers;


-- Display all products

SELECT * FROM products;


-- Display all orders

SELECT * FROM orders;


-- Display all order items

SELECT * FROM order_items;


-- Display all payments

SELECT * FROM payments;


-- ============================================================
-- FINAL VERIFICATION
-- ============================================================

SHOW DATABASES;

USE retail_sales_db;

SHOW TABLES;


-- ============================================================
-- END OF SET 1 - RETAIL SALES REPORTING
-- ============================================================
