-- ⚙️ Create New DB
DROP DATABASE IF EXISTS cinema_analytics;
CREATE DATABASE cinema_analytics;
USE cinema_analytics;

-- ========================
-- 1️⃣ OLTP Schema
-- ========================

-- 👥 Customers
CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

-- 🏢 Theaters
CREATE TABLE theaters (
    theater_id INT PRIMARY KEY,
    name VARCHAR(100),
    city VARCHAR(50),
    capacity INT
);

-- 🎬 Shows
CREATE TABLE shows (
    show_id INT PRIMARY KEY,
    movie_title VARCHAR(100),
    genre VARCHAR(50),
    theater_id INT,
    show_datetime DATETIME,
    ticket_price DECIMAL(10,2),
    currency VARCHAR(10),
    FOREIGN KEY (theater_id) REFERENCES theaters(theater_id)
);

-- 🎟️ Bookings
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    show_id INT,
    booking_time DATETIME,
    check_in_status BOOLEAN,
    tickets INT,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (show_id) REFERENCES shows(show_id)
);

-- ✅ Sample Inserts

INSERT INTO customers VALUES
(1, 'Alice', 'alice@cinema.com'),
(2, 'Bob', 'bob@cinema.com'),
(3, 'Carol', 'carol@cinema.com');

INSERT INTO theaters VALUES
(1, 'Cineplex Downtown', 'New York', 200),
(2, 'Grand Screens', 'Chicago', 150);

INSERT INTO shows VALUES
(101, 'Avengers', 'Action', 1, '2025-08-05 18:00:00', 15.00, 'USD'),
(102, 'Inside Out 2', 'Animation', 2, '2025-08-06 16:00:00', 12.00, 'USD'),
(103, 'Oppenheimer', 'Drama', 1, '2025-08-06 20:00:00', 18.00, 'USD');

INSERT INTO bookings VALUES
(1001, 1, 101, '2025-08-01 10:00:00', TRUE, 2),
(1002, 2, 102, '2025-08-03 14:00:00', TRUE, 3),
(1003, 3, 103, '2025-08-04 16:00:00', FALSE, 1);

-- ========================
-- 2️⃣ Data Warehouse (Star Schema)
-- ========================

-- 🧑‍🎓 dim_customer
CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

-- 🎞️ dim_movie
CREATE TABLE dim_movie (
    movie_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(100),
    genre VARCHAR(50)
);

-- 📆 dim_time
CREATE TABLE dim_time (
    date_id DATE PRIMARY KEY,
    day INT,
    month INT,
    year INT,
    weekday VARCHAR(10)
);

-- 📊 fact_bookings
CREATE TABLE fact_bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    movie_id INT,
    date_id DATE,
    tickets INT,
    normalized_price DECIMAL(10,2),
    total_amount DECIMAL(10,2),
    check_in_status BOOLEAN,
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (movie_id) REFERENCES dim_movie(movie_id),
    FOREIGN KEY (date_id) REFERENCES dim_time(date_id)
);

-- ========================
-- 3️⃣ ETL Steps
-- ========================

-- 📌 Step 1: Load dim_customer
INSERT INTO dim_customer
SELECT * FROM customers;

-- 📌 Step 2: Load dim_movie (remove duplicates)
INSERT INTO dim_movie (title, genre)
SELECT DISTINCT movie_title, genre FROM shows;

-- 📌 Step 3: Load dim_time from show_datetime
INSERT INTO dim_time (date_id, day, month, year, weekday)
SELECT DISTINCT 
    DATE(show_datetime),
    DAY(show_datetime),
    MONTH(show_datetime),
    YEAR(show_datetime),
    DAYNAME(show_datetime)
FROM shows;

-- 📌 Step 4: Load fact_bookings
-- Normalize USD → USD = 1.0 (can expand with CASE later)
INSERT INTO fact_bookings (
    booking_id, customer_id, movie_id, date_id,
    tickets, normalized_price, total_amount, check_in_status
)
SELECT 
    b.booking_id,
    b.customer_id,
    m.movie_id,
    DATE(s.show_datetime),
    b.tickets,
    s.ticket_price * 1.0,
    b.tickets * s.ticket_price * 1.0,
    b.check_in_status
FROM bookings b
JOIN shows s ON b.show_id = s.show_id
JOIN dim_movie m ON s.movie_title = m.title AND s.genre = m.genre;

-- ========================
-- 4️⃣ OLAP Reports
-- ========================

-- 📊 1. Occupancy Rate by Movie
SELECT 
    m.title,
    SUM(f.tickets) AS total_tickets,
    t.capacity,
    ROUND(SUM(f.tickets) / t.capacity * 100, 2) AS occupancy_percent
FROM fact_bookings f
JOIN dim_movie m ON f.movie_id = m.movie_id
JOIN shows s ON m.title = s.movie_title
JOIN theaters t ON s.theater_id = t.theater_id
GROUP BY m.title, t.capacity;

-- 🎭 2. Genre-Based Ticket Trend
SELECT 
    m.genre,
    t.month,
    SUM(f.tickets) AS total_tickets_sold
FROM fact_bookings f
JOIN dim_movie m ON f.movie_id = m.movie_id
JOIN dim_time t ON f.date_id = t.date_id
GROUP BY m.genre, t.month
ORDER BY t.month, m.genre;

-- 🔁 3. Real-Time OLTP Check-in Status
SELECT 
    c.name, s.movie_title, b.check_in_status
FROM bookings b



JOIN customers c ON b.customer_id = c.customer_id
JOIN shows s ON b.show_id = s.show_id;

-- 📈 4. OLAP Historical Attendance Summary


SELECT 
    m.title,
    SUM(f.tickets) AS total_tickets,
    ROUND(AVG(f.total_amount), 2) AS avg_spent
FROM fact_bookings f
JOIN dim_movie m ON f.movie_id = m.movie_id
GROUP BY m.title;

