-- 🎯 DROP DATABASE IF EXISTS
DROP DATABASE IF EXISTS ecommerce_warehouse;

-- 🛠️ CREATE DATABASE
CREATE DATABASE ecommerce_warehouse;

-- 🗃️ USE THE DATABASE
USE ecommerce_warehouse;
-- PRODUCTS
CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    subcategory VARCHAR(50)
);

INSERT INTO products VALUES
(1, 'Laptop', 'Electronics', 'Computers'),
(2, 'Smartphone', 'Electronics', 'Mobiles'),
(3, 'Headphones', 'Electronics', 'Audio'),
(4, 'T-shirt', 'Apparel', 'Men'),
(5, 'Dress', 'Apparel', 'Women');

-- CUSTOMERS
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    region VARCHAR(50)
);

INSERT INTO customers VALUES
(101, 'Alice', 'F', 'North'),
(102, 'Bob', 'M', 'South'),
(103, 'Carol', 'F', 'East');

-- ORDERS
CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

INSERT IN

TO orders VALUES
(1001, 101, '2025-06-15'),
(1002, 101, '2025-07-10'),
(1003, 102, '2025-07-20'),
(1004, 103, '2025-08-01');

-- ORDER ITEMS
CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

INSERT INTO order_items VALUES
(1, 1001, 1, 1, 900.00),
(2, 1001, 3, 2, 50.00),
(3, 1002, 2, 1, 700.00),
(4, 1003, 5, 1, 300.00),
(5, 1004, 4, 3, 20.00),
(6, 1004, 3, 1, 50.00);

-- DROP WAREHOUSE TABLES IF EXIST
DROP TABLE IF EXISTS dim_date, dim_product, dim_customer, fact_orders;

-- DIM DATE
CREATE TABLE dim_date (
    date_id DATE PRIMARY KEY,
    year INT,
    quarter INT,
    month INT,
    week INT,
    day INT
);

-- DIM PRODUCT
CREATE TABLE dim_product (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    subcategory VARCHAR(50)
);

-- DIM CUSTOMER
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    region VARCHAR(50)
);

-- FACT TABLE
CREATE TABLE fact_orders (
    order_item_id INT PRIMARY KEY,
    order_id INT,
    date_id DATE,
    customer_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    total_amount DECIMAL(10,2),
    FOREIGN KEY (date_id) REFERENCES dim_date(date_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id)
);

-- POPULATE dim_date
INSERT INTO dim_date (date_id, year, quarter, month, week, day)
SELECT DISTINCT 
    o.order_date,
    YEAR(o.order_date),
    QUARTER(o.order_date),
    MONTH(o.order_date),
    WEEK(o.order_date),
    DAY(o.order_date)
FROM orders o;

-- POPULATE dim_product
INSERT INTO dim_product
SELECT * FROM products;

-- POPULATE dim_customer
INSERT INTO dim_customer
SELECT * FROM customers;

-- POPULATE fact_orders
INSERT INTO fact_orders (order_item_id, order_id, date_id, customer_id, product_id, quantity, unit_price, total_amount)
SELECT 
    oi.order_item_id,
    o.order_id,
    o.order_date,
    o.customer_id,
    oi.product_id,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price)
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id;

SELECT 
    dp.product_name,
    SUM(fo.quantity) AS total_sold,
    RANK() OVER (ORDER BY SUM(fo.quantity) DESC) AS sales_rank
FROM fact_orders fo
JOIN dim_product dp ON fo.product_id = dp.product_id
GROUP BY dp.product_name;

SELECT 
    dd.year, dd.month,
    dp.category,
    SUM(fo.total_amount) AS revenue
FROM fact_orders fo
JOIN dim_date dd ON fo.date_id = dd.date_id
JOIN dim_product dp ON fo.product_id = dp.product_id
GROUP BY dd.year, dd.month, dp.category
ORDER BY dd.year, dd.month, dp.category;

SELECT 
    dp.category,
    dp.subcategory,
    SUM(fo.quantity) AS total_sold
FROM fact_orders fo
JOIN dim_product dp ON fo.product_id = dp.product_id
GROUP BY dp.category, dp.subcategory;

SELECT 
    dc.region,
    SUM(fo.total_amount) AS total_revenue
FROM fact_orders fo
JOIN dim_customer dc ON fo.customer_id = dc.customer_id
GROUP BY dc.region;
