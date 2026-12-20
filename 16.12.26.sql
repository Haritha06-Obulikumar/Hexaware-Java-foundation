
-- ============================================================
-- SET 1: BANK FUNDS TRANSFER
-- ============================================================


-- ============================================================
-- TASK 1: CREATE DATABASE AND TABLES
-- ============================================================

DROP DATABASE IF EXISTS bank_transfer_db;

CREATE DATABASE bank_transfer_db;

USE bank_transfer_db;


-- ------------------------------------------------------------
-- CREATE ACCOUNTS TABLE
-- ------------------------------------------------------------

CREATE TABLE accounts (
    account_id INT PRIMARY KEY,
    account_holder VARCHAR(100) NOT NULL,
    balance DECIMAL(12,2) NOT NULL,
    account_status VARCHAR(20) DEFAULT 'ACTIVE',

    CHECK (balance >= 0),

    CHECK (account_status IN ('ACTIVE', 'INACTIVE', 'BLOCKED'))
) ENGINE = InnoDB;


-- ------------------------------------------------------------
-- CREATE TRANSACTIONS TABLE
-- ------------------------------------------------------------

CREATE TABLE transactions (
    transaction_id INT PRIMARY KEY AUTO_INCREMENT,
    account_id INT NOT NULL,
    transfer_ref VARCHAR(30),
    transaction_type VARCHAR(20) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    balance_after DECIMAL(12,2) NOT NULL,
    transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    description VARCHAR(200),

    CHECK (amount > 0),

    CHECK (balance_after >= 0),

    CHECK (transaction_type IN ('DEBIT', 'CREDIT', 'FEE')),

    FOREIGN KEY (account_id)
    REFERENCES accounts(account_id)
) ENGINE = InnoDB;


-- ============================================================
-- TASK 2: INSERT SAMPLE ACCOUNT DATA
-- ============================================================

INSERT INTO accounts
(account_id, account_holder, balance, account_status)
VALUES
(101, 'Alice', 50000.00, 'ACTIVE'),
(102, 'Bala', 30000.00, 'ACTIVE'),
(103, 'Chitra', 25000.00, 'ACTIVE'),
(104, 'David', 15000.00, 'INACTIVE');


-- Insert opening balance transactions

INSERT INTO transactions
(account_id, transfer_ref, transaction_type,
 amount, balance_after, description)
VALUES
(101, 'OPEN101', 'CREDIT', 50000, 50000, 'Opening balance'),
(102, 'OPEN102', 'CREDIT', 30000, 30000, 'Opening balance'),
(103, 'OPEN103', 'CREDIT', 25000, 25000, 'Opening balance'),
(104, 'OPEN104', 'CREDIT', 15000, 15000, 'Opening balance');


-- ============================================================
-- TASK 3: FUNDS TRANSFER USING TRANSACTIONS
-- START TRANSACTION, COMMIT AND ROLLBACK
-- ============================================================

-- Create a procedure for safe money transfer.

DROP PROCEDURE IF EXISTS transfer_funds;

DELIMITER $$

CREATE PROCEDURE transfer_funds(
    IN sender_id INT,
    IN receiver_id INT,
    IN transfer_amount DECIMAL(12,2)
)

BEGIN

    DECLARE sender_balance DECIMAL(12,2);
    DECLARE sender_status VARCHAR(20);
    DECLARE receiver_status VARCHAR(20);
    DECLARE receiver_balance DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Validate amount

    IF transfer_amount IS NULL OR transfer_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid transfer amount';
    END IF;

    IF sender_id = receiver_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Sender and receiver must differ';
    END IF;

    -- Lock sender and receiver accounts

    SELECT balance, account_status
    INTO sender_balance, sender_status
    FROM accounts
    WHERE account_id = sender_id
    FOR UPDATE;

    SELECT balance, account_status
    INTO receiver_balance, receiver_status
    FROM accounts
    WHERE account_id = receiver_id
    FOR UPDATE;

    -- Validate account status

    IF sender_status <> 'ACTIVE'
       OR receiver_status <> 'ACTIVE' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Account is not active';

    END IF;

    -- Validate sender balance

    IF sender_balance < transfer_amount THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient account balance';

    END IF;

    -- Debit sender

    UPDATE accounts
    SET balance = balance - transfer_amount
    WHERE account_id = sender_id;

    -- Credit receiver

    UPDATE accounts
    SET balance = balance + transfer_amount
    WHERE account_id = receiver_id;

    -- Record debit transaction

    INSERT INTO transactions
    (account_id, transfer_ref, transaction_type,
     amount, balance_after, description)

    SELECT
        account_id,
        CONCAT('TR', sender_id, receiver_id),
        'DEBIT',
        transfer_amount,
        balance,
        'Funds transferred to another account'
    FROM accounts
    WHERE account_id = sender_id;

    -- Record credit transaction

    INSERT INTO transactions
    (account_id, transfer_ref, transaction_type,
     amount, balance_after, description)

    SELECT
        account_id,
        CONCAT('TR', sender_id, receiver_id),
        'CREDIT',
        transfer_amount,
        balance,
        'Funds received from another account'
    FROM accounts
    WHERE account_id = receiver_id;

    -- Both operations succeed

    COMMIT;

END$$

DELIMITER ;


-- Execute successful transfer

CALL transfer_funds(101, 102, 5000);


-- Verify updated balances

SELECT * FROM accounts;


-- ============================================================
-- TASK 4: DEMONSTRATE FAILURE AND ROLLBACK
-- ============================================================

-- Create procedure to demonstrate deliberate failure.
-- The second update violates the balance CHECK constraint.
-- The exception handler automatically rolls back the debit.

DROP PROCEDURE IF EXISTS demonstrate_rollback;

DELIMITER $$

CREATE PROCEDURE demonstrate_rollback()

BEGIN

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN

        ROLLBACK;

        SELECT
            'Transaction failed successfully rolled back'
            AS rollback_result;

    END;

    START TRANSACTION;

    -- Debit Alice's account

    UPDATE accounts
    SET balance = balance - 2000
    WHERE account_id = 101;

    -- Deliberate failure:
    -- Negative balance violates CHECK constraint.

    UPDATE accounts
    SET balance = -100
    WHERE account_id = 102;

    -- This statement will not execute.

    COMMIT;

END$$

DELIMITER ;


-- Check balances before failure

SELECT account_id, account_holder, balance
FROM accounts;


-- Execute deliberate failure

CALL demonstrate_rollback();


-- Verify that the original balances are restored

SELECT account_id, account_holder, balance
FROM accounts;


-- ============================================================
-- TASK 5: SAVEPOINT AND ROLLBACK TO SAVEPOINT
-- ============================================================

-- Transfer amount should remain successful.
-- Only the fee-posting operation should be undone.

START TRANSACTION;


-- Debit Alice

UPDATE accounts
SET balance = balance - 3000
WHERE account_id = 101;


-- Credit Bala

UPDATE accounts
SET balance = balance + 3000
WHERE account_id = 102;


-- Record debit

INSERT INTO transactions
(account_id, transfer_ref, transaction_type,
 amount, balance_after, description)

SELECT
    account_id,
    'TR_SAVEPOINT_01',
    'DEBIT',
    3000,
    balance,
    'Transfer to Bala'
FROM accounts
WHERE account_id = 101;


-- Record credit

INSERT INTO transactions
(account_id, transfer_ref, transaction_type,
 amount, balance_after, description)

SELECT
    account_id,
    'TR_SAVEPOINT_01',
    'CREDIT',
    3000,
    balance,
    'Received from Alice'
FROM accounts
WHERE account_id = 102;


-- Create savepoint after successful transfer

SAVEPOINT after_transfer;


-- Attempt to post transfer fee

UPDATE accounts
SET balance = balance - 100
WHERE account_id = 101;


-- Record fee

INSERT INTO transactions
(account_id, transfer_ref, transaction_type,
 amount, balance_after, description)

SELECT
    account_id,
    'TR_SAVEPOINT_01',
    'FEE',
    100,
    balance,
    'Transfer processing fee'
FROM accounts
WHERE account_id = 101;


-- Undo only the fee operations

ROLLBACK TO SAVEPOINT after_transfer;


-- Keep the actual transfer

COMMIT;


-- Verify balances

SELECT * FROM accounts;


-- Verify transfer and fee records

SELECT *
FROM transactions
WHERE transfer_ref = 'TR_SAVEPOINT_01';


-- ============================================================
-- TASK 6: MONTHLY STATEMENT USING CTE
-- ROW_NUMBER() AND LAG()
-- ============================================================

-- CTE = Common Table Expression.
-- ROW_NUMBER() assigns a sequence number.
-- LAG() retrieves the previous transaction balance.

WITH monthly_statement AS
(

    SELECT
        t.transaction_id,
        t.account_id,
        a.account_holder,
        t.transfer_ref,
        t.transaction_type,
        t.amount,
        t.balance_after,
        t.transaction_date,

        ROW_NUMBER() OVER (
            PARTITION BY t.account_id
            ORDER BY t.transaction_date, t.transaction_id
        ) AS row_number,

        LAG(t.balance_after, 1, NULL) OVER (
            PARTITION BY t.account_id
            ORDER BY t.transaction_date, t.transaction_id
        ) AS previous_balance

    FROM transactions t

    JOIN accounts a
    ON t.account_id = a.account_id

    WHERE t.transaction_date >=
          DATE_SUB(CURDATE(), INTERVAL 1 MONTH)

)

SELECT
    transaction_id,
    account_id,
    account_holder,
    transfer_ref,
    transaction_type,
    amount,
    previous_balance,
    balance_after,
    row_number,
    transaction_date

FROM monthly_statement

ORDER BY account_id, transaction_date, transaction_id;


-- ============================================================
-- TASK 7: DEMONSTRATE AUTOCOMMIT
-- ============================================================

-- Check current autocommit setting

SELECT @@autocommit AS autocommit_status;


-- Turn autocommit ON

SET autocommit = 1;


-- Update account balance.
-- This statement is automatically committed.

UPDATE accounts
SET balance = balance + 100
WHERE account_id = 101;


-- Verify automatically committed update

SELECT * FROM accounts
WHERE account_id = 101;


-- Reverse the test update.
-- This change is also automatically committed.

UPDATE accounts
SET balance = balance - 100
WHERE account_id = 101;


-- Verify original balance is restored

SELECT * FROM accounts
WHERE account_id = 101;


-- ============================================================
-- TASK 8: DEMONSTRATE MANUAL TRANSACTION AND ROLLBACK
-- ============================================================

-- Turn autocommit OFF

SET autocommit = 0;


START TRANSACTION;


-- Temporary balance update

UPDATE accounts
SET balance = balance - 500
WHERE account_id = 101;


-- View temporary balance in this session

SELECT * FROM accounts
WHERE account_id = 101;


-- Undo the update

ROLLBACK;


-- Verify original balance

SELECT * FROM accounts
WHERE account_id = 101;


-- Restore autocommit

SET autocommit = 1;


-- ============================================================
-- TASK 9: FINAL ACCOUNT STATEMENT
-- ============================================================

SELECT
    a.account_id,
    a.account_holder,
    a.balance,
    a.account_status,
    COUNT(t.transaction_id) AS total_transactions

FROM accounts a

LEFT JOIN transactions t
ON a.account_id = t.account_id

GROUP BY
    a.account_id,
    a.account_holder,
    a.balance,
    a.account_status

ORDER BY a.account_id;


-- ============================================================
-- TASK 10: FINAL DATABASE VERIFICATION
-- ============================================================

SHOW TABLES;


-- Display all accounts

SELECT * FROM accounts;


-- Display all transactions

SELECT * FROM transactions;


-- ============================================================
-- END OF SET 1 - BANK FUNDS TRANSFER
-- ============================================================
