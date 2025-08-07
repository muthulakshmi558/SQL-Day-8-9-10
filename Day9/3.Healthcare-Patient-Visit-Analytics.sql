-- Step 1: Create database
CREATE DATABASE healthcare_analytics;
USE healthcare_analytics;

-- Step 2: Create OLTP Tables
CREATE TABLE departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100)
);

CREATE TABLE doctors (
    doctor_id INT PRIMARY KEY,
    doctor_name VARCHAR(100),
    dept_id INT,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE patients (
    patient_id INT PRIMARY KEY,
    patient_name VARCHAR(100),
    gender VARCHAR(10),
    birthdate DATE
);

CREATE TABLE appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT,
    doctor_id INT,
    appointment_date DATETIME,
    checkin_time DATETIME,
    checkout_time DATETIME,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
);

-- Step 3: Insert Sample OLTP Data

-- Departments
INSERT INTO departments VALUES 
(1, 'Cardiology'), 
(2, 'Neurology'), 
(3, 'Dermatology');

-- Doctors
INSERT INTO doctors VALUES 
(101, 'Dr. A Kumar', 1),
(102, 'Dr. B Singh', 2),
(103, 'Dr. C Patel', 3);

-- Patients
INSERT INTO patients VALUES 
(201, 'John Doe', 'Male', '1990-05-01'),
(202, 'Jane Smith', 'Female', '1985-11-23'),
(203, 'Ali Khan', 'Male', '1995-07-12');

-- Appointments
INSERT INTO appointments VALUES
(301, 201, 101, '2024-08-01 09:00:00', '2024-08-01 08:55:00', '2024-08-01 09:20:00'),
(302, 202, 102, '2024-08-01 10:00:00', '2024-08-01 10:05:00', '2024-08-01 10:30:00'),
(303, 203, 103, '2024-08-02 11:00:00', '2024-08-02 11:02:00', '2024-08-02 11:18:00'),
(304, 201, 101, '2024-08-03 09:00:00', '2024-08-03 08:50:00', '2024-08-03 09:10:00');

-- Step 4: Create Star Schema for Data Warehouse

-- Time Dimension
CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    date DATE,
    day_name VARCHAR(10),
    month INT,
    year INT
);

-- Doctor Dimension
CREATE TABLE dim_doctor (
    doctor_id INT PRIMARY KEY,
    doctor_name VARCHAR(100),
    dept_name VARCHAR(100)
);

-- Patient Dimension
CREATE TABLE dim_patient (
    patient_id INT PRIMARY KEY,
    patient_name VARCHAR(100),
    gender VARCHAR(10),
    birth_year INT
);

-- Fact Table
CREATE TABLE fact_visits (
    visit_id INT PRIMARY KEY,
    time_id INT,
    doctor_id INT,
    patient_id INT,
    wait_time_mins INT,
    visit_duration_mins INT,
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id),
    FOREIGN KEY (doctor_id) REFERENCES dim_doctor(doctor_id),
    FOREIGN KEY (patient_id) REFERENCES dim_patient(patient_id)
);

-- Step 5: ETL – Load Dimension and Fact Tables

-- Load dim_time
INSERT INTO dim_time
SELECT
    ROW_NUMBER() OVER () AS time_id,
    DATE(appointment_date) AS date,
    DAYNAME(appointment_date),
    MONTH(appointment_date),
    YEAR(appointment_date)
FROM appointments
GROUP BY DATE(appointment_date);

-- Load dim_doctor
INSERT INTO dim_doctor
SELECT 
    d.doctor_id,
    d.doctor_name,
    dept.dept_name
FROM doctors d
JOIN departments dept ON d.dept_id = dept.dept_id;

-- Load dim_patient
INSERT INTO dim_patient
SELECT 
    patient_id,
    patient_name,
    gender,
    YEAR(birthdate)
FROM patients;

-- Load fact_visits
INSERT INTO fact_visits
SELECT 
    a.appointment_id AS visit_id,
    t.time_id,
    a.doctor_id,
    a.patient_id,
    TIMESTAMPDIFF(MINUTE, a.checkin_time, a.appointment_date) AS wait_time_mins,
    TIMESTAMPDIFF(MINUTE, a.checkin_time, a.checkout_time) AS visit_duration_mins
FROM appointments a
JOIN (
    SELECT
        DATE,
        time_id
    FROM dim_time
) t ON DATE(a.appointment_date) = t.date;

-- Step 6: OLAP Reports

-- A. Average Wait Time Per Doctor
SELECT 
    d.doctor_name,
    AVG(f.wait_time_mins) AS avg_wait_time
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.doctor_name;

-- B. Department-wise Visit Count
SELECT 
    d.dept_name,
    COUNT(*) AS total_visits
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.dept_name;

-- C. Compare OLTP Appointment Data vs OLAP Aggregation
-- OLTP Granular View
SELECT 
    d.doctor_name,
    a.appointment_date,
    TIMESTAMPDIFF(MINUTE, a.checkin_time, a.appointment_date) AS wait_time
FROM appointments a
JOIN doctors d ON a.doctor_id = d.doctor_id;

-- OLAP Summary View
SELECT 
    d.doctor_name,
    AVG(f.wait_time_mins) AS avg_wait_time
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.doctor_name;
