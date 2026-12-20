
-- ============================================================
-- SET 3: HOSPITAL PATIENT RECORDS
-- ============================================================


-- ============================================================
-- TASK 1: NORMALIZE THE DATABASE TO 3NF
-- ============================================================

-- Original wide table contains:
-- Patient, Address, Doctor, Department,
-- Visit Date, Diagnosis, Prescription and Bill Amount.

-- 1NF: Store atomic values and separate each visit.
-- 2NF: Separate patient and doctor details from visit details.
-- 3NF: Separate department details from doctor details.

-- Final normalized tables:
-- Patient, Doctor, Department, Visit and Billing.


-- ============================================================
-- TASK 2: CREATE DATABASE AND TABLES WITH CONSTRAINTS
-- ============================================================

-- Create the main database

CREATE DATABASE IF NOT EXISTS hospital_db;

USE hospital_db;


-- Create Department table

CREATE TABLE IF NOT EXISTS Department (
    department_id INT PRIMARY KEY AUTO_INCREMENT,
    department_name VARCHAR(100) NOT NULL UNIQUE
);


-- Create Patient table

CREATE TABLE IF NOT EXISTS Patient (
    patient_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_name VARCHAR(100) NOT NULL,
    address VARCHAR(200),
    phone VARCHAR(15) UNIQUE
);


-- Create Doctor table

CREATE TABLE IF NOT EXISTS Doctor (
    doctor_id INT PRIMARY KEY AUTO_INCREMENT,
    doctor_name VARCHAR(100) NOT NULL,
    department_id INT NOT NULL,

    FOREIGN KEY (department_id)
    REFERENCES Department(department_id)
);


-- Create Visit table

CREATE TABLE IF NOT EXISTS Visit (
    visit_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    visit_date DATE NOT NULL,
    diagnosis VARCHAR(200),
    prescription VARCHAR(200),

    CHECK (visit_date >= '1900-01-01'),

    FOREIGN KEY (patient_id)
    REFERENCES Patient(patient_id),

    FOREIGN KEY (doctor_id)
    REFERENCES Doctor(doctor_id)
);


-- Create Billing table

CREATE TABLE IF NOT EXISTS Billing (
    bill_id INT PRIMARY KEY AUTO_INCREMENT,
    visit_id INT NOT NULL UNIQUE,
    bill_amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) DEFAULT 'OPEN',

    CHECK (bill_amount >= 0),

    CHECK (status IN ('OPEN', 'PAID', 'CANCELLED')),

    FOREIGN KEY (visit_id)
    REFERENCES Visit(visit_id)
);


-- ============================================================
-- TASK 3: CREATE DATABASE, RENAME TABLE,
--         DROP AND RECREATE DATABASE
-- ============================================================

-- Create a separate demonstration database

DROP DATABASE IF EXISTS hospital_demo;

CREATE DATABASE hospital_demo;


-- Rename Patient table

RENAME TABLE Patient TO Patient_Details;


-- Rename the table back to its original name

RENAME TABLE Patient_Details TO Patient;


-- Drop the demonstration database

DROP DATABASE IF EXISTS hospital_demo;


-- Recreate the demonstration database

CREATE DATABASE hospital_demo;


-- Verify database creation

SHOW DATABASES;


-- Select the main database

USE hospital_db;


-- ============================================================
-- TASK 4: INSERT, UPDATE, DELETE AND RETRIEVE DATA
-- ============================================================


-- 4.1 INSERT DEPARTMENT RECORDS

INSERT INTO Department (department_name)
VALUES
('Cardiology'),
('Neurology'),
('Orthopedics'),
('General Medicine');


-- 4.2 INSERT PATIENT RECORDS

INSERT INTO Patient (patient_name, address, phone)
VALUES
('Arun', 'Salem', '9876500001'),
('Priya', 'Erode', '9876500002'),
('Kumar', 'Chennai', '9876500003'),
('Divya', 'Coimbatore', '9876500004');


-- 4.3 INSERT DOCTOR RECORDS

INSERT INTO Doctor (doctor_name, department_id)
VALUES
('Dr. Ravi', 1),
('Dr. Kumar', 2),
('Dr. Suresh', 3),
('Dr. Meena', 4);


-- 4.4 INSERT VISIT RECORDS

INSERT INTO Visit
(patient_id, doctor_id, visit_date, diagnosis, prescription)
VALUES
(1, 1, '2026-12-01', 'Blood Pressure', 'Medicine A'),
(2, 2, '2026-12-05', 'Migraine', 'Medicine B'),
(1, 1, '2026-12-10', 'Blood Pressure', 'Medicine C'),
(3, 3, '2026-11-15', 'Knee Pain', 'Medicine D'),
(4, 4, '2026-12-15', 'Fever', 'Medicine E');


-- 4.5 INSERT BILLING RECORDS

INSERT INTO Billing (visit_id, bill_amount)
VALUES
(1, 1500),
(2, 2000),
(3, 1000),
(4, 2500),
(5, 500);


-- 4.6 UPDATE PATIENT ADDRESS

UPDATE Patient
SET address = 'Bangalore'
WHERE patient_id = 1;


-- 4.7 UPDATE BILLING STATUS

UPDATE Billing
SET status = 'PAID'
WHERE bill_id = 1;


-- 4.8 DELETE A BILLING RECORD

DELETE FROM Billing
WHERE bill_id = 5;


-- 4.9 RETRIEVE PATIENTS VISITED IN DECEMBER 2026

SELECT
    p.patient_id,
    p.patient_name,
    v.visit_date,
    v.diagnosis
FROM Patient p
JOIN Visit v
ON p.patient_id = v.patient_id
WHERE v.visit_date >= '2026-12-01'
AND v.visit_date < '2027-01-01'
ORDER BY v.visit_date;


-- 4.10 RETRIEVE DOCTORS BY DEPARTMENT

SELECT
    d.doctor_id,
    d.doctor_name,
    dep.department_name
FROM Doctor d
JOIN Department dep
ON d.department_id = dep.department_id
ORDER BY dep.department_name;


-- 4.11 DISPLAY COMPLETE HOSPITAL VISIT DETAILS

SELECT
    p.patient_name,
    p.address,
    d.doctor_name,
    dep.department_name,
    v.visit_date,
    v.diagnosis,
    v.prescription,
    b.bill_amount,
    b.status
FROM Visit v

JOIN Patient p
ON v.patient_id = p.patient_id

JOIN Doctor d
ON v.doctor_id = d.doctor_id

JOIN Department dep
ON d.department_id = dep.department_id

LEFT JOIN Billing b
ON v.visit_id = b.visit_id

ORDER BY v.visit_date;


-- ============================================================
-- TASK 5: DIFFERENCE BETWEEN SQL AND NoSQL
-- ============================================================

-- SQL:
-- 1. Data is stored in tables and rows.
-- 2. Uses predefined schemas.
-- 3. Supports relational integrity and transactions.
-- 4. Supports vertical and horizontal scalability.
-- 5. Suitable for hospital records and banking systems.

-- NoSQL:
-- 1. Data is stored in documents, key-value pairs, etc.
-- 2. Supports flexible data structures.
-- 3. Consistency depends on database configuration.
-- 4. Often designed for horizontal scalability.
-- 5. Suitable for large-scale flexible applications.


-- ============================================================
-- FINAL VERIFICATION: DISPLAY ALL TABLES AND RECORDS
-- ============================================================

USE hospital_db;

SHOW TABLES;


-- Display Department records

SELECT * FROM Department;


-- Display Patient records

SELECT * FROM Patient;


-- Display Doctor records

SELECT * FROM Doctor;


-- Display Visit records

SELECT * FROM Visit;


-- Display Billing records

SELECT * FROM Billing;


-- ============================================================
-- END OF SET 3 - HOSPITAL PATIENT RECORDS
-- ============================================================
