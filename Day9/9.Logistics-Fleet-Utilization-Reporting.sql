-- STEP 1: Create Database
CREATE DATABASE logistics_reporting;
USE logistics_reporting;

-- STEP 2: OLTP Tables

CREATE TABLE drivers (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100),
    license_no VARCHAR(50),
    join_date DATE
);

CREATE TABLE vehicles (
    vehicle_id INT PRIMARY KEY,
    plate_no VARCHAR(20),
    vehicle_type VARCHAR(50),
    fuel_capacity DECIMAL(6,2)
);

CREATE TABLE routes (
    route_id INT PRIMARY KEY,
    origin VARCHAR(100),
    destination VARCHAR(100),
    distance_km DECIMAL(6,2)
);

CREATE TABLE deliveries (
    delivery_id INT PRIMARY KEY,
    driver_id INT,
    vehicle_id INT,
    route_id INT,
    delivery_date DATE,
    gps_start_lat DECIMAL(10,6),
    gps_start_lon DECIMAL(10,6),
    gps_end_lat DECIMAL(10,6),
    gps_end_lon DECIMAL(10,6),
    fuel_used DECIMAL(6,2),
    delivery_status VARCHAR(20),
    delivery_time_mins INT,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES vehicles(vehicle_id),
    FOREIGN KEY (route_id) REFERENCES routes(route_id)
);

-- STEP 3: Sample Data Inserts

-- Drivers
INSERT INTO drivers VALUES
(1, 'Ravi Kumar', 'TN1234567', '2021-01-15'),
(2, 'Meena R', 'KA7654321', '2022-03-10');

-- Vehicles
INSERT INTO vehicles VALUES
(1, 'TN09AX1234', 'Truck', 150.00),
(2, 'KA01BZ5678', 'Van', 80.00);

-- Routes
INSERT INTO routes VALUES
(1, 'Chennai', 'Coimbatore', 510.00),
(2, 'Bangalore', 'Hyderabad', 570.00);

-- Deliveries
INSERT INTO deliveries VALUES
(1001, 1, 1, 1, '2025-08-01', 13.0827, 80.2707, 11.0168, 76.9558, 120.00, 'Delivered', 420),
(1002, 2, 2, 2, '2025-08-02', 12.9716, 77.5946, 17.3850, 78.4867, 65.00, 'Delivered', 450),
(1003, 1, 1, 1, '2025-08-05', 13.0827, 80.2707, 11.0168, 76.9558, 130.00, 'Delivered', 430);

-- STEP 4: DW - Star Schema

-- Dimension: Driver
CREATE TABLE dim_driver (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100),
    license_no VARCHAR(50),
    join_date DATE
);

-- Dimension: Vehicle
CREATE TABLE dim_vehicle (
    vehicle_id INT PRIMARY KEY,
    plate_no VARCHAR(20),
    vehicle_type VARCHAR(50),
    fuel_capacity DECIMAL(6,2)
);

-- Dimension: Route
CREATE TABLE dim_route (
    route_id INT PRIMARY KEY,
    origin VARCHAR(100),
    destination VARCHAR(100),
    distance_km DECIMAL(6,2)
);

-- Dimension: Time
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    delivery_date DATE,
    day_of_week VARCHAR(10),
    month INT,
    year INT
);

-- Fact: Deliveries
CREATE TABLE fact_delivery (
    delivery_id INT PRIMARY KEY,
    driver_id INT,
    vehicle_id INT,
    route_id INT,
    time_id INT,
    fuel_used DECIMAL(6,2),
    delivery_time_mins INT,
    status VARCHAR(20),
    FOREIGN KEY (driver_id) REFERENCES dim_driver(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES dim_vehicle(vehicle_id),
    FOREIGN KEY (route_id) REFERENCES dim_route(route_id),
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id)
);

-- STEP 5: ETL - Load Dimensions

-- dim_driver
INSERT INTO dim_driver SELECT * FROM drivers;

-- dim_vehicle
INSERT INTO dim_vehicle SELECT * FROM vehicles;

-- dim_route
INSERT INTO dim_route SELECT * FROM routes;

-- dim_time
INSERT INTO dim_time
SELECT 
    ROW_NUMBER() OVER () AS time_id,
    d.delivery_date,
    DAYNAME(d.delivery_date),
    MONTH(d.delivery_date),
    YEAR(d.delivery_date)
FROM (SELECT DISTINCT delivery_date FROM deliveries) d;

-- STEP 6: ETL - Load Fact

INSERT INTO fact_delivery
SELECT 
    d.delivery_id,
    d.driver_id,
    d.vehicle_id,
    d.route_id,
    t.time_id,
    d.fuel_used,
    d.delivery_time_mins,
    d.delivery_status
FROM deliveries d
JOIN dim_time t ON d.delivery_date = t.delivery_date;

-- STEP 7: OLAP REPORTS

-- A. Fuel usage per trip
SELECT 
    f.delivery_id,
    r.origin,
    r.destination,
    v.plate_no,
    f.fuel_used,
    ROUND(r.distance_km / f.fuel_used, 2) AS km_per_litre
FROM fact_delivery f
JOIN dim_route r ON f.route_id = r.route_id
JOIN dim_vehicle v ON f.vehicle_id = v.vehicle_id;

-- B. Driver performance over time (avg delivery time)
SELECT 
    d.driver_name,
    t.month,
    t.year,
    ROUND(AVG(f.delivery_time_mins), 2) AS avg_delivery_time
FROM fact_delivery f
JOIN dim_driver d ON f.driver_id = d.driver_id
JOIN dim_time t ON f.time_id = t.time_id
GROUP BY d.driver_name, t.month, t.year
ORDER BY d.driver_name, t.year, t.month;

-- C. Route optimization (fuel efficiency per route)
SELECT 
    r.origin,
    r.destination,
    COUNT(*) AS trips,
    ROUND(AVG(f.fuel_used), 2) AS avg_fuel_used,
    ROUND(AVG(r.distance_km / f.fuel_used), 2) AS avg_km_per_litre
FROM fact_delivery f
JOIN dim_route r ON f.route_id = r.route_id
GROUP BY r.origin, r.destination
ORDER BY avg_km_per_litre DESC;
