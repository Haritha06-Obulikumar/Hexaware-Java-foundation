
-- ============================================================
-- SET 2: BANK LOAN PORTFOLIO
-- ============================================================


-- ============================================================
-- TASK 1: CREATE DATABASE AND TABLES
-- ============================================================

-- Create database

DROP DATABASE IF EXISTS bank_loan_db;

CREATE DATABASE bank_loan_db;

USE bank_loan_db;


-- ------------------------------------------------------------
-- CREATE BRANCHES TABLE
-- ------------------------------------------------------------

CREATE TABLE branches (
    branch_id INT PRIMARY KEY AUTO_INCREMENT,
    branch_name VARCHAR(100) NOT NULL,
    city VARCHAR(50) NOT NULL
);


-- ------------------------------------------------------------
-- CREATE CUSTOMERS TABLE
-- ------------------------------------------------------------

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE,
    address VARCHAR(200)
);


-- ------------------------------------------------------------
-- CREATE LOANS TABLE
-- ------------------------------------------------------------

CREATE TABLE loans (
    loan_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    branch_id INT NOT NULL,
    loan_type VARCHAR(50) NOT NULL,
    loan_amount DECIMAL(12,2) NOT NULL,
    loan_date DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'ACTIVE',

    CHECK (loan_amount > 0),

    CHECK (status IN ('ACTIVE', 'CLOSED', 'DEFAULTED')),

    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id),

    FOREIGN KEY (branch_id)
    REFERENCES branches(branch_id)
);


-- ------------------------------------------------------------
-- CREATE REPAYMENTS TABLE
-- ------------------------------------------------------------

CREATE TABLE repayments (
    repayment_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_id INT NOT NULL,
    installment_no INT NOT NULL,
    due_date DATE NOT NULL,
    payment_date DATE,
    amount_due DECIMAL(10,2) NOT NULL,
    amount_paid DECIMAL(10,2) DEFAULT 0,

    CHECK (amount_due >= 0),
    CHECK (amount_paid >= 0),

    UNIQUE (loan_id, installment_no),

    FOREIGN KEY (loan_id)
    REFERENCES loans(loan_id)
);


-- ------------------------------------------------------------
-- CREATE GUARANTORS TABLE
-- ------------------------------------------------------------

CREATE TABLE guarantors (
    guarantor_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_id INT NOT NULL,
    guarantor_customer_id INT NOT NULL,

    FOREIGN KEY (loan_id)
    REFERENCES loans(loan_id),

    FOREIGN KEY (guarantor_customer_id)
    REFERENCES customers(customer_id),

    UNIQUE (loan_id, guarantor_customer_id)
);


-- ============================================================
-- TASK 2: INSERT SAMPLE DATA
-- ============================================================


-- ------------------------------------------------------------
-- 2.1 INSERT BRANCHES
-- ------------------------------------------------------------

INSERT INTO branches
(branch_id, branch_name, city)
VALUES
(1, 'Chennai Main Branch', 'Chennai'),
(2, 'Salem Branch', 'Salem'),
(3, 'Coimbatore Branch', 'Coimbatore'),
(4, 'Madurai Branch', 'Madurai');


-- ------------------------------------------------------------
-- 2.2 INSERT CUSTOMERS
-- ------------------------------------------------------------

INSERT INTO customers
(customer_id, customer_name, phone, address)
VALUES
(1, 'Alice', '9876500001', 'Chennai'),
(2, 'Bala', '9876500002', 'Salem'),
(3, 'Chitra', '9876500003', 'Coimbatore'),
(4, 'David', '9876500004', 'Chennai'),
(5, 'Esha', '9876500005', 'Madurai'),
(6, 'Farhan', '9876500006', 'Trichy'),
(7, 'Gita', '9876500007', 'Salem'),
(8, 'Hari', '9876500008', 'Chennai');


-- ------------------------------------------------------------
-- 2.3 INSERT LOANS
-- ------------------------------------------------------------

INSERT INTO loans
(loan_id, customer_id, branch_id, loan_type,
 loan_amount, loan_date, status)
VALUES
(101, 1, 1, 'Home Loan', 500000, '2026-01-10', 'ACTIVE'),
(102, 1, 2, 'Personal Loan', 200000, '2026-02-15', 'ACTIVE'),
(103, 2, 1, 'Vehicle Loan', 300000, '2026-03-01', 'ACTIVE'),
(104, 3, 2, 'Home Loan', 700000, '2026-03-15', 'ACTIVE'),
(105, 4, 1, 'Personal Loan', 150000, '2026-04-01', 'ACTIVE'),
(106, 5, 3, 'Business Loan', 900000, '2026-05-10', 'ACTIVE'),
(107, 6, 3, 'Vehicle Loan', 400000, '2026-06-01', 'ACTIVE'),
(108, 7, 1, 'Education Loan', 250000, '2026-07-01', 'ACTIVE');


-- ------------------------------------------------------------
-- 2.4 INSERT REPAYMENTS
-- ------------------------------------------------------------

INSERT INTO repayments
(loan_id, installment_no, due_date,
 payment_date, amount_due, amount_paid)
VALUES

-- Loan 101: Four overdue installments

(101, 1, '2026-08-01', NULL, 10000, 0),
(101, 2, '2026-09-01', NULL, 10000, 0),
(101, 3, '2026-10-01', NULL, 10000, 0),
(101, 4, '2026-11-01', NULL, 10000, 0),
(101, 5, '2026-12-01', '2026-12-05', 10000, 10000),

-- Loan 102

(102, 1, '2026-12-01', '2026-12-01', 8000, 8000),

-- Loan 103: No repayment in the last 60 days

(103, 1, '2026-07-01', '2026-07-01', 9000, 9000),

-- Loan 104

(104, 1, '2026-11-30', '2026-11-30', 12000, 12000),

-- Loan 105: No repayment records

-- Loan 106

(106, 1, '2026-12-10', '2026-12-10', 15000, 15000),

-- Loan 107: Old repayment

(107, 1, '2026-06-15', '2026-06-15', 7000, 7000),

-- Loan 108

(108, 1, '2026-12-05', '2026-12-05', 6000, 6000);


-- ------------------------------------------------------------
-- 2.5 INSERT GUARANTORS
-- ------------------------------------------------------------

INSERT INTO guarantors
(loan_id, guarantor_customer_id)
VALUES
(101, 2),
(102, 3),
(103, 1),
(104, 5),
(105, 6),
(106, 2),
(107, 4);


-- ============================================================
-- TASK 3: TEN ADVANCED SQL REPORTING QUERIES
-- ============================================================


-- ------------------------------------------------------------
-- QUERY 1: LOANS OVERDUE BY MORE THAN THREE INSTALLMENTS
-- ------------------------------------------------------------

SELECT
    l.loan_id,
    c.customer_name,
    l.loan_amount,
    COUNT(r.repayment_id) AS overdue_installments

FROM loans l

JOIN customers c
ON l.customer_id = c.customer_id

JOIN repayments r
ON l.loan_id = r.loan_id

WHERE r.due_date < CURDATE()
AND r.amount_paid < r.amount_due

GROUP BY
    l.loan_id,
    c.customer_name,
    l.loan_amount

HAVING COUNT(r.repayment_id) > 3;


-- ------------------------------------------------------------
-- QUERY 2: CUSTOMERS WITH LOANS IN MORE THAN ONE BRANCH
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT l.branch_id) AS total_branches

FROM customers c

JOIN loans l
ON c.customer_id = l.customer_id

GROUP BY
    c.customer_id,
    c.customer_name

HAVING COUNT(DISTINCT l.branch_id) > 1;


-- ------------------------------------------------------------
-- QUERY 3: GUARANTORS WHO ARE ALSO BORROWERS
-- SELF JOIN
-- ------------------------------------------------------------

SELECT
    c1.customer_id,
    c1.customer_name AS guarantor_name,
    g.loan_id AS guaranteed_loan_id,
    l.loan_id AS borrowed_loan_id

FROM guarantors g

JOIN customers c1
ON g.guarantor_customer_id = c1.customer_id

JOIN loans l
ON c1.customer_id = l.customer_id

ORDER BY c1.customer_id;


-- ------------------------------------------------------------
-- QUERY 4: BRANCHES WITH NO LOANS
-- LEFT JOIN
-- ------------------------------------------------------------

SELECT
    b.branch_id,
    b.branch_name,
    b.city

FROM branches b

LEFT JOIN loans l
ON b.branch_id = l.branch_id

WHERE l.loan_id IS NULL;


-- ------------------------------------------------------------
-- QUERY 5: CORRELATED SUBQUERY
-- CUSTOMERS WHOSE BRANCH LOAN EXPOSURE
-- EXCEEDS THE BRANCH AVERAGE LOAN AMOUNT
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    c.customer_name,
    b.branch_name,
    SUM(l.loan_amount) AS customer_exposure

FROM customers c

JOIN loans l
ON c.customer_id = l.customer_id

JOIN branches b
ON l.branch_id = b.branch_id

GROUP BY
    c.customer_id,
    c.customer_name,
    l.branch_id,
    b.branch_name

HAVING SUM(l.loan_amount) >
(
    SELECT AVG(l2.loan_amount)
    FROM loans l2
    WHERE l2.branch_id = l.branch_id
);


-- ------------------------------------------------------------
-- QUERY 6: UNCORRELATED SUBQUERY
-- CUSTOMERS WHOSE TOTAL LOAN EXPOSURE
-- EXCEEDS THE BANK-WIDE AVERAGE CUSTOMER EXPOSURE
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    c.customer_name,
    SUM(l.loan_amount) AS total_loan_exposure

FROM customers c

JOIN loans l
ON c.customer_id = l.customer_id

GROUP BY
    c.customer_id,
    c.customer_name

HAVING SUM(l.loan_amount) >
(
    SELECT AVG(customer_exposure)
    FROM
    (
        SELECT
            customer_id,
            SUM(loan_amount) AS customer_exposure
        FROM loans
        GROUP BY customer_id
    ) AS average_exposure
);


-- ------------------------------------------------------------
-- QUERY 7: EXISTS AND NOT EXISTS
-- CUSTOMERS WITH A LOAN BUT NO REPAYMENT
-- IN THE LAST 60 DAYS
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    c.customer_name

FROM customers c

WHERE EXISTS
(
    SELECT 1
    FROM loans l
    WHERE l.customer_id = c.customer_id
)

AND NOT EXISTS
(
    SELECT 1
    FROM loans l
    JOIN repayments r
    ON l.loan_id = r.loan_id

    WHERE l.customer_id = c.customer_id
    AND r.payment_date >= DATE_SUB(CURDATE(), INTERVAL 60 DAY)
    AND r.payment_date <= CURDATE()
    AND r.amount_paid > 0
);


-- ------------------------------------------------------------
-- QUERY 8: NESTED SUBQUERY
-- BRANCHES WHOSE HIGHEST LOAN IS GREATER
-- THAN THE AVERAGE OF ALL BRANCH MAXIMUMS
-- ------------------------------------------------------------

SELECT
    b.branch_id,
    b.branch_name,
    (
        SELECT MAX(l.loan_amount)
        FROM loans l
        WHERE l.branch_id = b.branch_id
    ) AS highest_loan

FROM branches b

WHERE
(
    SELECT MAX(l.loan_amount)
    FROM loans l
    WHERE l.branch_id = b.branch_id
)
>
(
    SELECT AVG(branch_maximum)
    FROM
    (
        SELECT
            MAX(loan_amount) AS branch_maximum
        FROM loans
        GROUP BY branch_id
    ) AS branch_averages
);


-- ------------------------------------------------------------
-- QUERY 9: LOANS GREATER THAN THE OVERALL AVERAGE LOAN AMOUNT
-- UNCORRELATED SUBQUERY
-- ------------------------------------------------------------

SELECT
    l.loan_id,
    c.customer_name,
    l.loan_type,
    l.loan_amount

FROM loans l

JOIN customers c
ON l.customer_id = c.customer_id

WHERE l.loan_amount >
(
    SELECT AVG(loan_amount)
    FROM loans
)

ORDER BY l.loan_amount DESC;


-- ------------------------------------------------------------
-- QUERY 10: CUSTOMERS WITH MULTIPLE LOANS
-- ------------------------------------------------------------

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(l.loan_id) AS total_loans,
    SUM(l.loan_amount) AS total_exposure

FROM customers c

JOIN loans l
ON c.customer_id = l.customer_id

GROUP BY
    c.customer_id,
    c.customer_name

HAVING COUNT(l.loan_id) > 1

ORDER BY total_exposure DESC;


-- ============================================================
-- TASK 4: VERIFY ALL TABLE RECORDS
-- ============================================================


-- Display branches

SELECT * FROM branches;


-- Display customers

SELECT * FROM customers;


-- Display loans

SELECT * FROM loans;


-- Display repayments

SELECT * FROM repayments;


-- Display guarantors

SELECT * FROM guarantors;


-- ============================================================
-- TASK 5: FINAL DATABASE VERIFICATION
-- ============================================================

USE bank_loan_db;

SHOW TABLES;


-- ============================================================
-- END OF SET 2 - BANK LOAN PORTFOLIO
-- ============================================================
