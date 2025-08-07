-- 1. STAR SCHEMA SETUP
CREATE DATABASE retail_sales_db;

-- Step 2: Use the database
USE retail_sales_db;
-- DIMENSION: time_dim
CREATE TABLE time_dim (
    time_id INT PRIMARY KEY,
    date DATE,
    day_name VARCHAR(10),
    month INT,
    quarter INT,
    year INT
);

-- DIMENSION: store_dim
CREATE TABLE store_dim (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(100),
    location VARCHAR(100)
);

-- DIMENSION: product_dim
CREATE TABLE product_dim (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    brand VARCHAR(50)
);

-- DIMENSION: customer_dim
CREATE TABLE customer_dim (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    gender VARCHAR(10),
    city VARCHAR(100)
);

-- FACT TABLE: fact_sales
CREATE TABLE fact_sales (
    sale_id INT PRIMARY KEY,
    time_id INT,
    store_id INT,
    product_id INT,
    customer_id INT,
    quantity INT,
    total_amount DECIMAL(10,2),
    FOREIGN KEY (time_id) REFERENCES time_dim(time_id),
    FOREIGN KEY (store_id) REFERENCES store_dim(store_id),
    FOREIGN KEY (product_id) REFERENCES product_dim(product_id),
    FOREIGN KEY (customer_id) REFERENCES customer_dim(customer_id)
);

-- 2. INSERT SAMPLE VALUES

-- Time Dimension
INSERT INTO time_dim VALUES
(1, '2024-01-05', 'Friday', 1, 1, 2024),
(2, '2024-01-06', 'Saturday', 1, 1, 2024),
(3, '2024-02-15', 'Thursday', 2, 1, 2024),
(4, '2024-03-20', 'Wednesday', 3, 1, 2024);

-- Store Dimension
INSERT INTO store_dim VALUES
(1, 'SuperMart - NY', 'New York'),
(2, 'SuperMart - LA', 'Los Angeles');

-- Product Dimension
INSERT INTO product_dim VALUES
(1, 'Shampoo', 'Personal Care', 'Dove'),
(2, 'Toothpaste', 'Oral Care', 'Colgate'),
(3, 'Laptop', 'Electronics', 'Dell');

-- Customer Dimension
INSERT INTO customer_dim VALUES
(1, 'Alice', 'Female', 'New York'),
(2, 'Bob', 'Male', 'LA'),
(3, 'Clara', 'Female', 'Chicago');

-- Fact Sales (Simulate ETL - daily load from OLTP)
INSERT INTO fact_sales VALUES
(1, 1, 1, 1, 1, 2, 15.00),
(2, 2, 1, 2, 2, 1, 5.50),
(3, 3, 2, 3, 3, 1, 800.00),
(4, 4, 2, 1, 1, 1, 7.50);

-- 3. OLAP QUERIES

-- A. Daily Sales
SELECT
    td.date,
    SUM(fs.total_amount) AS total_sales
FROM fact_sales fs
JOIN time_dim td ON fs.time_id = td.time_id
GROUP BY td.date
ORDER BY td.date;

-- B. Monthly Sales
SELECT
    td.month,
    td.year,
    SUM(fs.total_amount) AS monthly_sales
FROM fact_sales fs
JOIN time_dim td ON fs.time_id = td.time_id
GROUP BY td.year, td.month
ORDER BY td.year, td.month;

-- C. Quarterly Sales
SELECT
    td.quarter,
    td.year,
    SUM(fs.total_amount) AS quarterly_sales
FROM fact_sales fs
JOIN time_dim td ON fs.time_id = td.time_id
GROUP BY td.year, td.quarter
ORDER BY td.year, td.quarter;

-- 4. STAR vs SNOWFLAKE DESIGN

-- STAR: All dimensions are denormalized (current setup).
-- SNOWFLAKE: Example – product_dim split:

-- (Only for demo — do not run with current star schema unless migrating)

-- -- Snowflake model:
-- CREATE TABLE category_dim (
--     category_id INT PRIMARY KEY,
--     category_name VARCHAR(50)
-- );

-- CREATE TABLE brand_dim (
--     brand_id INT PRIMARY KEY,
--     brand_name VARCHAR(50)
-- );

-- ALTER TABLE product_dim DROP COLUMN category, DROP COLUMN brand;
-- ALTER TABLE product_dim ADD category_id INT, ADD brand_id INT;
-- -- Then link via foreign keys

-- STAR SCHEMA ADVANTAGES:
-- ✅ Faster OLAP query performance (fewer joins)
-- ✅ Simpler query structure
-- ❌ Slight data redundancy

-- SNOWFLAKE SCHEMA ADVANTAGES:
-- ✅ Better normalization, avoids redundancy
-- ❌ More complex queries with more joins
-- ❌ Slower OLAP performance compared to star

-- 5. OLTP NOTES (Simulated via INSERTS)
-- In real systems, transactions are logged into an OLTP system in real-time,
-- and then ETL is used daily to populate the fact_sales table in the warehouse.

-- ETL typically includes:
-- - Data cleaning
-- - Deduplication
-- - Dimension lookups & key mapping
-- - Aggregation if needed
