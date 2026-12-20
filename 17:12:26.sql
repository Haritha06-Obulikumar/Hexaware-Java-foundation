
-- ============================================================
-- SET 1: RETAIL ORDER FULFILMENT
-- DATABASE: retail_fulfilment_db
-- ============================================================


-- ============================================================
-- TASK 1: CREATE DATABASE AND TABLES
-- ============================================================

DROP DATABASE IF EXISTS retail_fulfilment_db;

CREATE DATABASE retail_fulfilment_db;

USE retail_fulfilment_db;


-- CREATE CUSTOMERS TABLE

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    city VARCHAR(50)
) ENGINE = InnoDB;


-- CREATE PRODUCTS TABLE

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    supplier_name VARCHAR(100),
    stock_qty INT NOT NULL,
    reorder_level INT DEFAULT 10,
    status VARCHAR(20) DEFAULT 'ACTIVE',

    CHECK (selling_price >= 0),
    CHECK (cost_price >= 0),
    CHECK (stock_qty >= 0),
    CHECK (reorder_level >= 0),
    CHECK (status IN ('ACTIVE', 'INACTIVE'))
) ENGINE = InnoDB;


-- CREATE ORDERS TABLE

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    order_number VARCHAR(30) UNIQUE,
    customer_id INT NOT NULL,
    order_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) DEFAULT 'PENDING',

    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id),

    CHECK (status IN ('PENDING', 'PROCESSING',
                      'COMPLETED', 'CANCELLED'))
) ENGINE = InnoDB;


-- CREATE ORDER ITEMS TABLE

CREATE TABLE order_items (
    item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
    REFERENCES products(product_id),

    CHECK (quantity > 0),
    CHECK (unit_price >= 0)
) ENGINE = InnoDB;


-- CREATE FOLLOW-UP TABLE

CREATE TABLE order_followups (
    followup_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL UNIQUE,
    followup_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(200),

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
);


SELECT 'TASK 1: DATABASE AND TABLES CREATED'
AS task_status;


-- ============================================================
-- TASK 2: INSERT SAMPLE DATA
-- ============================================================


-- INSERT CUSTOMERS

INSERT INTO customers
(customer_id, customer_name, email, city)
VALUES
(1, 'Arun Kumar', 'arun@gmail.com', 'Chennai'),
(2, 'Priya Sharma', 'priya@gmail.com', 'Salem'),
(3, 'Rahul Raj', 'rahul@gmail.com', 'Coimbatore'),
(4, 'Divya Sri', 'divya@gmail.com', 'Erode');


-- INSERT PRODUCTS

INSERT INTO products
(product_id, product_name, selling_price,
 cost_price, supplier_name, stock_qty,
 reorder_level, status)
VALUES
(101, 'Laptop', 55000, 45000, 'Tech Supplier', 20, 5, 'ACTIVE'),
(102, 'Mobile', 25000, 20000, 'Mobile Supplier', 8, 10, 'ACTIVE'),
(103, 'Keyboard', 1500, 900, 'ABC Traders', 50, 10, 'ACTIVE'),
(104, 'Mouse', 800, 400, 'XYZ Traders', 5, 10, 'ACTIVE'),
(105, 'Monitor', 12000, 9500, 'Display Supplier', 15, 5, 'ACTIVE'),
(106, 'Printer', 9000, 7000, 'Print Supplier', 30, 10, 'INACTIVE');


-- INSERT AN OLD PENDING ORDER
-- Used for the cursor and follow-up demonstration.

INSERT INTO orders
(order_number, customer_id, order_date, status)
VALUES
('OLD-ORDER-001', 1,
 DATE_SUB(NOW(), INTERVAL 5 DAY), 'PENDING'),
('OLD-ORDER-002', 2,
 DATE_SUB(NOW(), INTERVAL 1 DAY), 'PENDING'),
('OLD-ORDER-003', 3,
 DATE_SUB(NOW(), INTERVAL 6 DAY), 'COMPLETED');


-- INSERT ORDER ITEMS

INSERT INTO order_items
(order_id, product_id, quantity, unit_price)
VALUES
(1, 101, 1, 55000),
(2, 103, 2, 1500),
(3, 105, 1, 12000);


SELECT 'TASK 2: SAMPLE DATA INSERTED'
AS task_status;


-- ============================================================
-- TASK 3: CREATE VIEWS
-- vw_order_summary AND vw_low_stock
-- ============================================================


-- VIEW 1: ORDER SUMMARY
-- Hides cost_price and supplier_name.

CREATE OR REPLACE VIEW vw_order_summary AS

SELECT
    o.order_id,
    o.order_number,
    c.customer_name,
    c.city,
    o.order_date,
    o.status,
    COUNT(oi.item_id) AS total_items,
    COALESCE(SUM(oi.quantity), 0) AS total_quantity,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0)
    AS order_subtotal

FROM orders o

JOIN customers c
ON o.customer_id = c.customer_id

LEFT JOIN order_items oi
ON o.order_id = oi.order_id

GROUP BY
    o.order_id,
    o.order_number,
    c.customer_name,
    c.city,
    o.order_date,
    o.status;


-- DISPLAY ORDER SUMMARY

SELECT 'TASK 3A: ORDER SUMMARY VIEW'
AS task_name;

SELECT * FROM vw_order_summary;


-- VIEW 2: LOW STOCK PRODUCTS

CREATE OR REPLACE VIEW vw_low_stock AS

SELECT
    product_id,
    product_name,
    stock_qty,
    reorder_level,
    status

FROM products

WHERE stock_qty <= reorder_level
AND status = 'ACTIVE';


-- DISPLAY LOW STOCK PRODUCTS

SELECT 'TASK 3B: LOW STOCK VIEW'
AS task_name;

SELECT * FROM vw_low_stock;


-- UPDATABLE VIEW WITH CHECK OPTION

CREATE OR REPLACE VIEW vw_active_products AS

SELECT
    product_id,
    product_name,
    stock_qty,
    status

FROM products

WHERE status = 'ACTIVE'

WITH CHECK OPTION;


-- UPDATE STOCK THROUGH THE VIEW

UPDATE vw_active_products

SET stock_qty = stock_qty + 5

WHERE product_id = 102;


-- VERIFY UPDATABLE VIEW

SELECT * FROM vw_active_products;


-- IMPORTANT:
-- The following statement will FAIL because
-- the view permits only ACTIVE products.
--
-- UPDATE vw_active_products
-- SET status = 'INACTIVE'
-- WHERE product_id = 101;
--
-- WITH CHECK OPTION prevents rows from violating
-- the view's WHERE condition.


SELECT 'TASK 3: VIEWS CREATED SUCCESSFULLY'
AS task_status;


-- ============================================================
-- TASK 4: STORED PROCEDURE sp_place_order
-- IN PARAMETERS AND OUT PARAMETER
-- TRANSACTION AND ROLLBACK HANDLER
-- ============================================================


DROP PROCEDURE IF EXISTS sp_place_order;

DELIMITER $$

CREATE PROCEDURE sp_place_order(

    IN p_customer_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_order_number VARCHAR(30)

)

BEGIN

    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_product_status VARCHAR(20);
    DECLARE v_order_id INT;
    DECLARE v_count INT;

    -- Rollback if any SQL error occurs.

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN

        ROLLBACK;

        SET p_order_number = NULL;

        RESIGNAL;

    END;


    SET p_order_number = NULL;

    START TRANSACTION;


    -- Validate quantity.

    IF p_quantity IS NULL OR p_quantity <= 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity must be greater than zero';

    END IF;


    -- Validate customer.

    SELECT COUNT(*)
    INTO v_count

    FROM customers

    WHERE customer_id = p_customer_id;


    IF v_count = 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Customer does not exist';

    END IF;


    -- Check whether product exists.

    SELECT COUNT(*)
    INTO v_count

    FROM products

    WHERE product_id = p_product_id;


    IF v_count = 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Product does not exist';

    END IF;


    -- Lock product row and retrieve stock.

    SELECT
        stock_qty,
        selling_price,
        status

    INTO
        v_stock,
        v_price,
        v_product_status

    FROM products

    WHERE product_id = p_product_id

    FOR UPDATE;


    -- Validate product status.

    IF v_product_status <> 'ACTIVE' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Product is inactive';

    END IF;


    -- Validate available stock.

    IF v_stock < p_quantity THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock available';

    END IF;


    -- Insert order.

    INSERT INTO orders
    (customer_id, status)

    VALUES
    (p_customer_id, 'PROCESSING');


    SET v_order_id = LAST_INSERT_ID();


    -- Generate order number.

    SET p_order_number =
        CONCAT('ORD-', LPAD(v_order_id, 6, '0'));


    UPDATE orders

    SET order_number = p_order_number

    WHERE order_id = v_order_id;


    -- Insert order item.

    INSERT INTO order_items
    (order_id, product_id, quantity, unit_price)

    VALUES
    (v_order_id, p_product_id, p_quantity, v_price);


    -- Reduce available stock.

    UPDATE products

    SET stock_qty = stock_qty - p_quantity

    WHERE product_id = p_product_id;


    -- Commit all operations.

    COMMIT;


END$$

DELIMITER ;


-- EXECUTE STORED PROCEDURE

SET @new_order_number = NULL;

CALL sp_place_order(1, 103, 3, @new_order_number);


-- DISPLAY GENERATED ORDER NUMBER

SELECT @new_order_number AS generated_order_number;


-- VERIFY ORDER

SELECT * FROM orders;


-- VERIFY ORDER ITEMS

SELECT * FROM order_items;


-- VERIFY UPDATED STOCK

SELECT * FROM products;


SELECT 'TASK 4: STORED PROCEDURE EXECUTED'
AS task_status;


-- ============================================================
-- TASK 5: STORED FUNCTION
-- fn_order_total_with_tax
-- ============================================================


DROP FUNCTION IF EXISTS fn_order_total_with_tax;

DELIMITER $$

CREATE FUNCTION fn_order_total_with_tax(
    p_order_id INT
)

RETURNS DECIMAL(12,2)

DETERMINISTIC

READS SQL DATA

BEGIN

    DECLARE v_subtotal DECIMAL(12,2);

    -- Calculate order subtotal.

    SELECT
        COALESCE(SUM(quantity * unit_price), 0)

    INTO v_subtotal

    FROM order_items

    WHERE order_id = p_order_id;


    -- Add 18% GST for demonstration.

    RETURN ROUND(v_subtotal * 1.18, 2);

END$$

DELIMITER ;


-- USE FUNCTION INSIDE SELECT

SELECT
    order_id,
    order_number,
    fn_order_total_with_tax(order_id)
    AS total_with_tax

FROM orders;


-- FUNCTION VS PROCEDURE COMPARISON

SELECT
    'FUNCTION' AS object_type,
    'Returns a value using RETURN'
    AS description

UNION ALL

SELECT
    'PROCEDURE',
    'Executes operations and can use OUT parameters';


SELECT 'TASK 5: STORED FUNCTION CREATED'
AS task_status;


-- ============================================================
-- TASK 6: CURSOR-BASED PROCEDURE
-- NOT FOUND HANDLER
-- PENDING ORDERS MORE THAN THREE DAYS
-- ============================================================


DROP PROCEDURE IF EXISTS sp_pending_order_followups_cursor;

DELIMITER $$

CREATE PROCEDURE sp_pending_order_followups_cursor()

BEGIN

    DECLARE v_done INT DEFAULT 0;

    DECLARE v_order_id INT;
    DECLARE v_order_number VARCHAR(30);


    -- Cursor selects old pending orders.

    DECLARE order_cursor CURSOR FOR

        SELECT
            order_id,
            order_number

        FROM orders

        WHERE status = 'PENDING'

        AND order_date < DATE_SUB(NOW(), INTERVAL 3 DAY);


    -- NOT FOUND handler stops the loop.

    DECLARE CONTINUE HANDLER FOR NOT FOUND

        SET v_done = 1;


    OPEN order_cursor;


    read_loop: LOOP

        FETCH order_cursor

        INTO v_order_id, v_order_number;


        IF v_done = 1 THEN

            LEAVE read_loop;

        END IF;


        -- Insert follow-up record.

        INSERT IGNORE INTO order_followups

        (order_id, remarks)

        VALUES

        (
            v_order_id,
            CONCAT(
                'Follow-up required for ',
                v_order_number
            )
        );


    END LOOP;


    CLOSE order_cursor;


END$$

DELIMITER ;


-- EXECUTE CURSOR PROCEDURE

CALL sp_pending_order_followups_cursor();


-- DISPLAY FOLLOW-UP RECORDS

SELECT * FROM order_followups;


SELECT 'TASK 6: CURSOR PROCESSING COMPLETED'
AS task_status;


-- ============================================================
-- TASK 7: REWRITE CURSOR AS SET-BASED STATEMENT
-- ============================================================


-- Insert all qualifying follow-ups in one statement.

INSERT IGNORE INTO order_followups

(order_id, remarks)

SELECT
    order_id,

    CONCAT(
        'Follow-up required for ',
        order_number
    )

FROM orders

WHERE status = 'PENDING'

AND order_date < DATE_SUB(NOW(), INTERVAL 3 DAY);


-- VERIFY SET-BASED RESULTS

SELECT * FROM order_followups;


-- CURSOR VS SET-BASED COMPARISON

SELECT
    'CURSOR' AS method,
    'Processes one row at a time'
    AS working_method,
    'More procedural overhead'
    AS performance

UNION ALL

SELECT
    'SET-BASED',
    'Processes multiple rows in one SQL statement',
    'Generally more efficient for bulk operations';


SELECT 'TASK 7: SET-BASED PROCESSING COMPLETED'
AS task_status;


-- ============================================================
-- TASK 8: SIGNAL SQLSTATE 45000
-- BUSINESS ERROR HANDLING
-- ============================================================


DROP PROCEDURE IF EXISTS sp_validate_order_quantity;

DELIMITER $$

CREATE PROCEDURE sp_validate_order_quantity(

    IN p_quantity INT

)

BEGIN

    IF p_quantity <= 0 OR p_quantity IS NULL THEN

        SIGNAL SQLSTATE '45000'

        SET MESSAGE_TEXT =
        'Business Error: Order quantity must be positive';

    ELSE

        SELECT
            'Order quantity is valid'
            AS validation_result;

    END IF;

END$$

DELIMITER ;


-- CALLER EXECUTION: VALID INPUT

CALL sp_validate_order_quantity(5);


-- CALLER EXECUTION: INVALID INPUT
-- Uncomment the next statement to see SQLSTATE 45000.
--
-- CALL sp_validate_order_quantity(0);
--
-- MySQL Workbench will display the business error message
-- in the Action Output panel.


SELECT 'TASK 8: SIGNAL PROCEDURE CREATED'
AS task_status;


-- ============================================================
-- TASK 9: FINAL ORDER SUMMARY
-- ============================================================


SELECT
    order_id,
    order_number,
    customer_name,
    city,
    status,
    total_items,
    total_quantity,
    order_subtotal

FROM vw_order_summary

ORDER BY order_id;


-- DISPLAY ORDER TOTAL WITH TAX

SELECT
    order_id,
    order_number,
    fn_order_total_with_tax(order_id)
    AS total_with_tax

FROM orders;


-- ============================================================
-- TASK 10: FINAL DATABASE VERIFICATION
-- ============================================================


-- DISPLAY ALL CUSTOMERS

SELECT * FROM customers;


-- DISPLAY ALL PRODUCTS

SELECT * FROM products;


-- DISPLAY ALL ORDERS

SELECT * FROM orders;


-- DISPLAY ALL ORDER ITEMS

SELECT * FROM order_items;


-- DISPLAY LOW STOCK PRODUCTS

SELECT * FROM vw_low_stock;


-- DISPLAY FOLLOW-UP RECORDS

SELECT * FROM order_followups;


-- DISPLAY ALL TABLES

SHOW TABLES;


-- ============================================================
-- END OF SET 1: RETAIL ORDER FULFILMENT
-- ============================================================
