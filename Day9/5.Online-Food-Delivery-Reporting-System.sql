-- STEP 1: Create Database
CREATE DATABASE food_delivery_reporting;
USE food_delivery_reporting;

-- STEP 2: OLTP Tables
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(50)
);

CREATE TABLE drivers (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100),
    phone VARCHAR(15)
);

CREATE TABLE restaurants (
    restaurant_id INT PRIMARY KEY,
    restaurant_name VARCHAR(100),
    food_category VARCHAR(50),
    city VARCHAR(50)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    restaurant_id INT,
    driver_id INT,
    order_datetime DATETIME,
    delivery_datetime DATETIME,
    total_cost DECIMAL(10,2),
    delivery_fee DECIMAL(10,2),
    tax DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES restaurants(restaurant_id),
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
);

-- STEP 3: Insert OLTP Sample Data

-- Customers
INSERT INTO customers VALUES
(1, 'Arun Kumar', 'Chennai', 'South'),
(2, 'Meena R', 'Mumbai', 'West'),
(3, 'Ravi Sharma', 'Delhi', 'North');

-- Drivers
INSERT INTO drivers VALUES
(101, 'Karthik D', '9876543210'),
(102, 'Sunil P', '9123456780');

-- Restaurants
INSERT INTO restaurants VALUES
(201, 'Pizza Hub', 'Italian', 'Chennai'),
(202, 'Tandoori Treats', 'North Indian', 'Delhi'),
(203, 'Sushi House', 'Japanese', 'Mumbai');

-- Orders
INSERT INTO orders VALUES
(301, 1, 201, 101, '2024-08-01 18:00:00', '2024-08-01 18:40:00', 500.00, 50.00, 45.00),
(302, 2, 203, 102, '2024-08-01 19:00:00', '2024-08-01 19:30:00', 850.00, 70.00, 60.00),
(303, 3, 202, 101, '2024-08-02 12:30:00', '2024-08-02 13:20:00', 650.00, 60.00, 55.00),
(304, 1, 202, 102, '2024-08-03 20:00:00', '2024-08-03 20:50:00', 700.00, 65.00, 50.00);

-- STEP 4: Create Snowflake DW Schema

-- Dimension: Time
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    date DATE,
    hour INT,
    day_name VARCHAR(10),
    month INT,
    year INT
);

-- Dimension: Customer
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    city_id INT
);

-- Dimension: City
CREATE TABLE dim_city (
    city_id INT PRIMARY KEY,
    city_name VARCHAR(50),
    region VARCHAR(50)
);

-- Dimension: Restaurant
CREATE TABLE dim_restaurant (
    restaurant_id INT PRIMARY KEY,
    restaurant_name VARCHAR(100),
    food_category VARCHAR(50),
    city_id INT
);

-- Dimension: Driver
CREATE TABLE dim_driver (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100)
);

-- Fact Table
CREATE TABLE fact_orders (
    order_id INT PRIMARY KEY,
    time_id INT,
    customer_id INT,
    restaurant_id INT,
    driver_id INT,
    delivery_time_mins INT,
    food_cost DECIMAL(10,2),
    delivery_fee DECIMAL(10,2),
    tax DECIMAL(10,2),
    total_cost DECIMAL(10,2),
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
    FOREIGN KEY (driver_id) REFERENCES dim_driver(driver_id)
);

-- STEP 5: ETL – Load Dimensions

-- City Dimension
INSERT INTO dim_city VALUES
(1, 'Chennai', 'South'),
(2, 'Mumbai', 'West'),
(3, 'Delhi', 'North');

-- Time Dimension
INSERT INTO dim_time
SELECT 
    ROW_NUMBER() OVER () AS time_id,
    DATE(order_datetime),
    HOUR(order_datetime),
    DAYNAME(order_datetime),
    MONTH(order_datetime),
    YEAR(order_datetime)
FROM orders
GROUP BY DATE(order_datetime), HOUR(order_datetime), DAYNAME(order_datetime), MONTH(order_datetime), YEAR(order_datetime);

-- Customer Dimension
INSERT INTO dim_customer
SELECT 
    c.customer_id,
    c.customer_name,
    d.city_id
FROM customers c
JOIN dim_city d ON c.city = d.city_name;

-- Restaurant Dimension
INSERT INTO dim_restaurant
SELECT 
    r.restaurant_id,
    r.restaurant_name,
    r.food_category,
    d.city_id
FROM restaurants r
JOIN dim_city d ON r.city = d.city_name;

-- Driver Dimension
INSERT INTO dim_driver
SELECT driver_id, driver_name FROM drivers;

-- STEP 6: ETL – Load Fact Table

INSERT INTO fact_orders
SELECT 
    o.order_id,
    t.time_id,
    dc.customer_id,
    dr.restaurant_id,
    o.driver_id,
    TIMESTAMPDIFF(MINUTE, o.order_datetime, o.delivery_datetime) AS delivery_time_mins,
    (o.total_cost - o.delivery_fee - o.tax) AS food_cost,
    o.delivery_fee,
    o.tax,
    o.total_cost
FROM orders o
JOIN (
    SELECT * FROM dim_time
) t ON DATE(o.order_datetime) = t.date AND HOUR(o.order_datetime) = t.hour
JOIN dim_customer dc ON o.customer_id = dc.customer_id
JOIN dim_restaurant dr ON o.restaurant_id = dr.restaurant_id;

-- STEP 7: OLAP REPORTS

-- A. Average Delivery Time by Region
SELECT 
    c.region,
    AVG(f.delivery_time_mins) AS avg_delivery_time
FROM fact_orders f
JOIN dim_customer cu ON f.customer_id = cu.customer_id
JOIN dim_city c ON cu.city_id = c.city_id
GROUP BY c.region;

-- B. Food Category Trends
SELECT 
    r.food_category,
    COUNT(*) AS total_orders,
    AVG(f.food_cost) AS avg_cost
FROM fact_orders f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.food_category;

-- C. Vendor-wise KPIs
SELECT 
    r.restaurant_name,
    COUNT(*) AS total_orders,
    ROUND(AVG(f.delivery_time_mins), 2) AS avg_delivery_time,
    ROUND(SUM(f.total_cost), 2) AS total_revenue
FROM fact_orders f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_name;

-- D. City-wise KPIs
SELECT 
    city.city_name,
    COUNT(*) AS total_orders,
    ROUND(AVG(f.delivery_time_mins), 2) AS avg_delivery_time
FROM fact_orders f
JOIN dim_customer cu ON f.customer_id = cu.customer_id
JOIN dim_city city ON cu.city_id = city.city_id
GROUP BY city.city_name;
