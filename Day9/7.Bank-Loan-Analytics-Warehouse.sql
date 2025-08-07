-- STEP 1: Create Database
CREATE DATABASE bank_loan_analytics;
USE bank_loan_analytics;

-- STEP 2: OLTP Tables

CREATE TABLE branches (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(50)
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    dob DATE,
    city VARCHAR(50)
);

CREATE TABLE loans (
    loan_id INT PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    loan_type VARCHAR(50),
    amount DECIMAL(12,2),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

CREATE TABLE payments (
    payment_id INT PRIMARY KEY,
    loan_id INT,
    payment_date DATE,
    amount_paid DECIMAL(10,2),
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

-- STEP 3: Insert Sample Data

-- Branches
INSERT INTO branches VALUES
(1, 'Main Branch', 'Chennai'),
(2, 'City Center', 'Mumbai'),
(3, 'North Point', 'Delhi');

-- Customers
INSERT INTO customers VALUES
(101, 'Akhil Kumar', '1990-01-15', 'Chennai'),
(102, 'Rekha Sharma', '1985-06-25', 'Mumbai'),
(103, 'Surya Rao', '1978-10-12', 'Delhi');

-- Loans
INSERT INTO loans VALUES
(1001, 101, 1, 'Home Loan', 1500000, '2022-01-01', '2032-01-01', 'Active'),
(1002, 102, 2, 'Personal Loan', 500000, '2023-01-01', '2028-01-01', 'Defaulted'),
(1003, 103, 3, 'Car Loan', 800000, '2022-06-01', '2027-06-01', 'Closed');

-- Payments
INSERT INTO payments VALUES
(1, 1001, '2024-01-01', 15000),
(2, 1001, '2024-02-01', 15000),
(3, 1002, '2024-01-01', 10000),
(4, 1003, '2023-01-01', 20000),
(5, 1003, '2023-02-01', 20000),
(6, 1003, '2023-03-01', 20000);

-- STEP 4: Snowflake DW Schema

-- Dimension: Branch
CREATE TABLE dim_branch (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(50)
);

-- Dimension: Customer
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    dob DATE,
    city VARCHAR(50)
);

-- Dimension: Loan Product
CREATE TABLE dim_loan_product (
    loan_type VARCHAR(50) PRIMARY KEY
);

-- Dimension: Time
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    date DATE,
    month INT,
    year INT,
    day_name VARCHAR(10)
);

-- Fact: Loan Summary
CREATE TABLE fact_loans (
    loan_id INT PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    loan_type VARCHAR(50),
    amount DECIMAL(12,2),
    status VARCHAR(20),
    start_date DATE,
    end_date DATE,
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (branch_id) REFERENCES dim_branch(branch_id),
    FOREIGN KEY (loan_type) REFERENCES dim_loan_product(loan_type)
);

-- Fact: Payments
CREATE TABLE fact_payments (
    payment_id INT PRIMARY KEY,
    loan_id INT,
    time_id INT,
    amount_paid DECIMAL(10,2),
    FOREIGN KEY (loan_id) REFERENCES fact_loans(loan_id),
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id)
);

-- STEP 5: Load Dimensions

-- dim_branch
INSERT INTO dim_branch SELECT * FROM branches;

-- dim_customer
INSERT INTO dim_customer SELECT * FROM customers;

-- dim_loan_product
INSERT INTO dim_loan_product
SELECT DISTINCT loan_type FROM loans;

-- dim_time
INSERT INTO dim_time
SELECT 
    ROW_NUMBER() OVER () AS time_id,
    DISTINCT payment_date AS date,
    MONTH(payment_date),
    YEAR(payment_date),
    DAYNAME(payment_date)
FROM payments;

-- STEP 6: Load Fact Tables

-- fact_loans
INSERT INTO fact_loans
SELECT loan_id, customer_id, branch_id, loan_type, amount, status, start_date, end_date
FROM loans;

-- fact_payments
INSERT INTO fact_payments
SELECT 
    p.payment_id,
    p.loan_id,
    t.time_id,
    p.amount_paid
FROM payments p
JOIN dim_time t ON p.payment_date = t.date;

-- STEP 7: OLAP Reports

-- A. Default Rate by Branch
SELECT 
    b.branch_name,
    COUNT(CASE WHEN l.status = 'Defaulted' THEN 1 END) AS defaulted_loans,
    COUNT(*) AS total_loans,
    ROUND(100.0 * COUNT(CASE WHEN l.status = 'Defaulted' THEN 1 END) / COUNT(*), 2) AS default_rate_pct
FROM fact_loans l
JOIN dim_branch b ON l.branch_id = b.branch_id
GROUP BY b.branch_name;

-- B. Loan Product Performance
SELECT 
    l.loan_type,
    COUNT(*) AS total_loans,
    SUM(l.amount) AS total_amount,
    ROUND(AVG(p.amount_paid), 2) AS avg_payment
FROM fact_loans l
JOIN fact_payments p ON l.loan_id = p.loan_id
GROUP BY l.loan_type;

-- C. Risk Assessment (Loans with low/no payments)
SELECT 
    l.loan_id,
    c.customer_name,
    b.branch_name,
    l.loan_type,
    l.amount,
    l.status,
    IFNULL(SUM(p.amount_paid), 0) AS total_paid
FROM fact_loans l
JOIN dim_customer c ON l.customer_id = c.customer_id
JOIN dim_branch b ON l.branch_id = b.branch_id
LEFT JOIN fact_payments p ON l.loan_id = p.loan_id
GROUP BY l.loan_id, c.customer_name, b.branch_name, l.loan_type, l.amount, l.status
HAVING total_paid < (0.2 * l.amount);

-- D. Audit - Payment History by Date
SELECT 
    t.date,
    COUNT(*) AS num_payments,
    SUM(p.amount_paid) AS total_collected
FROM fact_payments p
JOIN dim_time t ON p.time_id = t.time_id
GROUP BY t.date
ORDER BY t.date;
