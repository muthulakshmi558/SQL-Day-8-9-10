-- ⚙️ Drop and Create Fresh DB
CREATE DATABASE airline_analytics;
USE airline_analytics;

-- ==========================================
-- 1️⃣ OLTP Tables (Transactional System)
-- ==========================================

-- 👥 Customers
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

-- 🛫 Flights
CREATE TABLE flights (
    flight_id INT PRIMARY KEY,
    flight_number VARCHAR(20),
    route_id INT,
    aircraft_id INT,
    scheduled_departure DATETIME,
    actual_departure DATETIME,
    scheduled_arrival DATETIME,
    actual_arrival DATETIME
);

-- 📍 Routes
CREATE TABLE routes (
    route_id INT PRIMARY KEY,
    origin VARCHAR(50),
    destination VARCHAR(50),
    carrier VARCHAR(50)
);

-- ✈️ Aircrafts
CREATE TABLE aircrafts (
    aircraft_id INT PRIMARY KEY,
    aircraft_model VARCHAR(50),
    capacity INT
);

-- 📦 Bookings
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    flight_id INT,
    booking_date DATE,
    check_in_status BOOLEAN,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (flight_id) REFERENCES flights(flight_id)
);

-- ✅ Sample Data

-- Customers
INSERT INTO customers VALUES
(1, 'Alice', 'alice@example.com'),
(2, 'Bob', 'bob@example.com'),
(3, 'Charlie', 'charlie@example.com');

-- Aircrafts
INSERT INTO aircrafts VALUES
(1, 'Boeing 737', 180),
(2, 'Airbus A320', 160);

-- Routes
INSERT INTO routes VALUES
(101, 'New York', 'Chicago', 'Delta'),
(102, 'Los Angeles', 'San Francisco', 'United'),
(103, 'Chicago', 'Boston', 'American');

-- Flights
INSERT INTO flights VALUES
(201, 'DL123', 101, 1, '2025-08-01 08:00:00', '2025-08-01 08:15:00', '2025-08-01 10:00:00', '2025-08-01 10:20:00'),
(202, 'UA456', 102, 2, '2025-08-01 09:30:00', '2025-08-01 09:28:00', '2025-08-01 10:45:00', '2025-08-01 10:47:00'),
(203, 'AA789', 103, 1, '2025-08-01 11:00:00', '2025-08-01 11:05:00', '2025-08-01 13:30:00', '2025-08-01 13:25:00');

-- Bookings
INSERT INTO bookings VALUES
(1001, 1, 201, '2025-07-25', TRUE),
(1002, 2, 202, '2025-07-26', TRUE),
(1003, 3, 203, '2025-07-27', FALSE);



-- 📅 Time Dimension
CREATE TABLE dim_time (
    date_id DATE PRIMARY KEY,
    day INT,
    month INT,
    year INT,
    weekday VARCHAR(10)
);

-- 🧭 Route Dimension
CREATE TABLE dim_route (
    route_id INT PRIMARY KEY,
    origin VARCHAR(50),
    destination VARCHAR(50),
    carrier VARCHAR(50)
);

-- ✈️ Aircraft Dimension
CREATE TABLE dim_aircraft (
    aircraft_id INT PRIMARY KEY,
    aircraft_model VARCHAR(50),
    capacity INT
);

-- 📊 Fact Table
CREATE TABLE fact_flights (
    flight_id INT PRIMARY KEY,
    route_id INT,
    aircraft_id INT,
    date_id DATE,
    departure_delay_minutes INT,
    arrival_delay_minutes INT,
    flight_duration_minutes INT,
    FOREIGN KEY (route_id) REFERENCES dim_route(route_id),
    FOREIGN KEY (aircraft_id) REFERENCES dim_aircraft(aircraft_id),
    FOREIGN KEY (date_id) REFERENCES dim_time(date_id)
);



--  Load Time Dimension
INSERT INTO dim_time (date_id, day, month, year, weekday)
SELECT DISTINCT 
    DATE(scheduled_departure),
    DAY(scheduled_departure),
    MONTH(scheduled_departure),
    YEAR(scheduled_departure),
    DAYNAME(scheduled_departure)
FROM flights;

--  Load Route Dimension
INSERT INTO dim_route
SELECT * FROM routes;

--  Load Aircraft Dimension
INSERT INTO dim_aircraft
SELECT * FROM aircrafts;

--  Load Fact Table
INSERT INTO fact_flights (
    flight_id, route_id, aircraft_id, date_id,
    departure_delay_minutes, arrival_delay_minutes, flight_duration_minutes
)
SELECT 
    f.flight_id,
    f.route_id,
    f.aircraft_id,
    DATE(f.scheduled_departure),
    TIMESTAMPDIFF(MINUTE, f.scheduled_departure, f.actual_departure),
    TIMESTAMPDIFF(MINUTE, f.scheduled_arrival, f.actual_arrival),
    TIMESTAMPDIFF(MINUTE, f.actual_departure, f.actual_arrival)
FROM flights f;



-- 1.  Average Delays by Route
SELECT 
    r.origin, r.destination, r.carrier,
    ROUND(AVG(f.departure_delay_minutes), 2) AS avg_departure_delay,
    ROUND(AVG(f.arrival_delay_minutes), 2) AS avg_arrival_delay
FROM fact_flights f
JOIN dim_route r ON f.route_id = r.route_id
GROUP BY r.origin, r.destination, r.carrier;

-- 2.  Carrier Ranking by On-Time Arrival
SELECT 
    r.carrier,
    ROUND(AVG(f.arrival_delay_minutes), 2) AS avg_arrival_delay,
    RANK() OVER (ORDER BY AVG(f.arrival_delay_minutes)) AS ontime_rank
FROM fact_flights f
JOIN dim_route r ON f.route_id = r.route_id
GROUP BY r.carrier;

-- 3.  Compare OLTP vs DWH (Example)
-- OLTP - Real-time check-in status
SELECT c.name, b.check_in_status, f.flight_number
FROM bookings b
JOIN customers c ON b.customer_id = c.customer_id
JOIN flights f ON b.flight_id = f.flight_id;

-- Warehouse - Historical delay trend
SELECT 
    t.weekday, 
    ROUND(AVG(f.arrival_delay_minutes), 2) AS avg_delay
FROM fact_flights f
JOIN dim_time t ON f.date_id = t.date_id
GROUP BY t.weekday
ORDER BY FIELD(t.weekday, 'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday');
