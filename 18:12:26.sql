
-- =====================================================
-- SET 1: RETAIL PRICE CHANGE AUDIT
-- =====================================================

CREATE DATABASE IF NOT EXISTS retail_audit_db;
USE retail_audit_db;

-- =====================================================
-- TASK 1: CREATE TABLES AND AFTER UPDATE TRIGGER
-- =====================================================

-- Product price table
CREATE TABLE IF NOT EXISTS product_price (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL
);

-- Audit table to maintain price change history
CREATE TABLE IF NOT EXISTS price_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample products
INSERT IGNORE INTO product_price VALUES
(1, 'Laptop', 40000, 45000),
(2, 'Mobile', 10000, 12000),
(3, 'Headphones', 1500, 2000),
(4, 'Keyboard', 500, 800),
(5, 'Mouse', 300, 500);

-- Remove old triggers before recreating
DROP TRIGGER IF EXISTS trg_price_audit;
DROP TRIGGER IF EXISTS trg_check_price;

DELIMITER //

-- AFTER UPDATE TRIGGER
CREATE TRIGGER trg_price_audit
AFTER UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF OLD.selling_price <> NEW.selling_price THEN
        INSERT INTO price_audit
        (product_id, old_price, new_price, changed_by)
        VALUES
        (NEW.product_id,
         OLD.selling_price,
         NEW.selling_price,
         CURRENT_USER());
    END IF;
END //

DELIMITER ;

-- =====================================================
-- TASK 2: BEFORE UPDATE TRIGGER
-- PREVENT SELLING PRICE BELOW COST PRICE
-- =====================================================

DELIMITER //

CREATE TRIGGER trg_check_price
BEFORE UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF NEW.selling_price < NEW.cost_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Error: Selling price cannot be below cost price';
    END IF;
END //

DELIMITER ;

-- =====================================================
-- TASK 3: TEST SINGLE-ROW AND MULTI-ROW UPDATES
-- =====================================================

-- Display original product prices
SELECT * FROM product_price;

-- SINGLE-ROW UPDATE
UPDATE product_price
SET selling_price = 47000
WHERE product_id = 1;

-- Check audit record
SELECT * FROM price_audit;

-- MULTI-ROW UPDATE
UPDATE product_price
SET selling_price = selling_price + 100
WHERE product_id IN (2, 3, 4);

-- Check updated products
SELECT * FROM product_price;

-- Check audit history
SELECT * FROM price_audit;

-- DEMONSTRATE FAILED UPDATE
-- Uncomment and execute separately to test the error.
-- This update should be rejected.

-- UPDATE product_price
-- SET selling_price = 30000
-- WHERE product_id = 1;

-- Verify that the original price remains unchanged
SELECT * FROM product_price;

-- =====================================================
-- TASK 4: TRIGGER RISKS AND USE CASES
-- =====================================================

-- TRIGGER RISKS:
-- 1. Hidden logic: Developers may not know
--    that an update automatically activates a trigger.
--
-- 2. Cascading effects: One trigger may cause
--    additional database operations.
--
-- USE CASES:
-- 1. Maintaining an audit history of price changes.
-- 2. Preventing invalid selling prices.
--
-- APPLICATION CODE IS BETTER WHEN:
-- Business logic is complex and requires
-- user interaction, API calls or detailed validation.

-- =====================================================
-- TASK 5: LIST TRIGGERS USING INFORMATION_SCHEMA
-- =====================================================

SELECT
    TRIGGER_NAME,
    EVENT_MANIPULATION,
    EVENT_OBJECT_TABLE,
    ACTION_TIMING,
    ACTION_STATEMENT
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'retail_audit_db';

-- =====================================================
-- FINAL OUTPUT: VIEW PRICE AUDIT HISTORY
-- =====================================================

SELECT
    audit_id,
    product_id,
    old_price,
    new_price,
    changed_by,
    changed_at
FROM price_audit
ORDER BY audit_id;

-- =====================================================
-- END OF SET 1
-- =====================================================
