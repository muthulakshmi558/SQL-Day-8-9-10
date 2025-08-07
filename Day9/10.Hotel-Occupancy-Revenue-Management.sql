-- ⚙️ Create New DB
DROP DATABASE IF EXISTS hotel_analytics;
CREATE DATABASE hotel_analytics;
USE hotel_analytics;

-- ========================
-- 1️⃣ OLTP SCHEMA
-- ========================

-- 👤 Guests
CREATE TABLE guests (
    guest_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

-- 🛏️ Rooms
CREATE TABLE rooms (
    room_id INT PRIMARY KEY,
    room_type VARCHAR(50),
    rate_per_night DECIMAL(10,2),
    capacity INT
);

-- 🧾 Services
CREATE TABLE services (
    service_id INT PRIMARY KEY,
    service_name VARCHAR(100),
    cost DECIMAL(10,2)
);

-- 📅 Bookings
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    guest_id INT,
    room_id INT,
    check_in DATE,
    check_out DATE,
    num_guests INT,
    FOREIGN KEY (guest_id) REFERENCES guests(guest_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
);

-- 🛎️ Booking_Services
CREATE TABLE booking_services (
    booking_id INT,
    service_id INT,
    quantity INT,
    PRIMARY KEY (booking_id, service_id),
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    FOREIGN KEY (service_id) REFERENCES services(service_id)
);

-- ✅ Sample Inserts

INSERT INTO guests VALUES 
(1, 'Alice', 'alice@hotel.com'),
(2, 'Bob', 'bob@hotel.com');

INSERT INTO rooms VALUES
(101, 'Deluxe', 120.00, 2),
(102, 'Suite', 200.00, 4),
(103, 'Standard', 80.00, 2);

INSERT INTO services VALUES
(1, 'Spa', 50.00),
(2, 'Breakfast', 15.00),
(3, 'Airport Pickup', 30.00);

INSERT INTO bookings VALUES
(1001, 1, 101, '2025-08-01', '2025-08-04', 2),
(1002, 2, 103, '2025-08-03', '2025-08-05', 1);

INSERT INTO booking_services VALUES
(1001, 1, 1),
(1001, 2, 3),
(1002, 2, 2);

-- ========================
-- 2️⃣ DATA WAREHOUSE – SNOWFLAKE SCHEMA
-- ========================

-- 🎯 dim_guest
CREATE TABLE dim_guest (
    guest_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

-- 🛌 dim_room_type
CREATE TABLE dim_room_type (
    room_type_id INT PRIMARY KEY AUTO_INCREMENT,
    room_type VARCHAR(50),
    capacity INT
);

-- 💲 dim_rate
CREATE TABLE dim_rate (
    rate_id INT PRIMARY KEY AUTO_INCREMENT,
    room_type_id INT,
    rate_per_night DECIMAL(10,2),
    FOREIGN KEY (room_type_id) REFERENCES dim_room_type(room_type_id)
);

-- ⏳ dim_time
CREATE TABLE dim_time (
    date_id DATE PRIMARY KEY,
    day INT,
    month INT,
    year INT,
    season VARCHAR(10)
);

-- 📊 fact_stays
CREATE TABLE fact_stays (
    booking_id INT PRIMARY KEY,
    guest_id INT,
    room_type_id INT,
    rate_id INT,
    check_in DATE,
    check_out DATE,
    nights INT,
    room_revenue DECIMAL(10,2),
    service_revenue DECIMAL(10,2),
    total_revenue DECIMAL(10,2),
    FOREIGN KEY (guest_id) REFERENCES dim_guest(guest_id),
    FOREIGN KEY (room_type_id) REFERENCES dim_room_type(room_type_id),
    FOREIGN KEY (rate_id) REFERENCES dim_rate(rate_id)
);

-- ========================
-- 3️⃣ ETL STEPS
-- ========================

-- Step 1: dim_guest
INSERT INTO dim_guest SELECT * FROM guests;

-- Step 2: dim_room_type
INSERT INTO dim_room_type (room_type, capacity)
SELECT DISTINCT room_type, capacity FROM rooms;

-- Step 3: dim_rate
INSERT INTO dim_rate (room_type_id, rate_per_night)
SELECT dr.room_type_id, r.rate_per_night
FROM rooms r
JOIN dim_room_type dr ON r.room_type = dr.room_type;

-- Step 4: dim_time (check-in + check-out)
INSERT INTO dim_time
SELECT DISTINCT
    d AS date_id,
    DAY(d), MONTH(d), YEAR(d),
    CASE 
        WHEN MONTH(d) IN (12,1,2) THEN 'Winter'
        WHEN MONTH(d) IN (3,4,5) THEN 'Spring'
        WHEN MONTH(d) IN (6,7,8) THEN 'Summer'
        ELSE 'Fall'
    END
FROM (
    SELECT check_in AS d FROM bookings
    UNION
    SELECT check_out AS d FROM bookings
) AS dates;

-- Step 5: fact_stays
INSERT INTO fact_stays (
    booking_id, guest_id, room_type_id, rate_id, check_in, check_out,
    nights, room_revenue, service_revenue, total_revenue
)
SELECT 
    b.booking_id,
    b.guest_id,
    dr.room_type_id,
    r.rate_id,
    b.check_in,
    b.check_out,
    DATEDIFF(b.check_out, b.check_in) AS nights,
    DATEDIFF(b.check_out, b.check_in) * r.rate_per_night AS room_revenue,
    IFNULL(bs.total_service, 0) AS service_revenue,
    DATEDIFF(b.check_out, b.check_in) * r.rate_per_night + IFNULL(bs.total_service, 0) AS total_revenue
FROM bookings b
JOIN rooms ro ON b.room_id = ro.room_id
JOIN dim_room_type dr ON ro.room_type = dr.room_type
JOIN dim_rate r ON r.room_type_id = dr.room_type_id AND r.rate_per_night = ro.rate_per_night
LEFT JOIN (
    SELECT booking_id, SUM(s.cost * bs.quantity) AS total_service
    FROM booking_services bs
    JOIN services s ON bs.service_id = s.service_id
    GROUP BY booking_id
) bs ON b.booking_id = bs.booking_id;

-- ========================
-- 4️⃣ OLAP REPORTS
-- ========================

-- 📅 1. Occupancy by Season
SELECT 
    t.season,
    COUNT(*) AS total_bookings,
    SUM(f.nights) AS total_nights,
    ROUND(AVG(f.nights), 2) AS avg_stay
FROM fact_stays f
JOIN dim_time t ON f.check_in = t.date_id
GROUP BY t.season;

-- 🛏️ 2. Room Type Profitability
SELECT 
    rt.room_type,
    COUNT(*) AS bookings,
    SUM(f.room_revenue) AS room_revenue,
    SUM(f.service_revenue) AS service_revenue,
    SUM(f.total_revenue) AS total
FROM fact_stays f
JOIN dim_room_type rt ON f.room_type_id = rt.room_type_id
GROUP BY rt.room_type
ORDER BY total DESC;

-- 💸 3. Revenue Trend by Month
SELECT 
    t.year, t.month,
    SUM(f.total_revenue) AS monthly_revenue
FROM fact_stays f
JOIN dim_time t ON f.check_in = t.date_id
GROUP BY t.year, t.month
ORDER BY t.year, t.month;

