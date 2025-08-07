CREATE DATABASE university_warehouse;
USE university_warehouse;


-- 👨‍🎓 Students
CREATE TABLE students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    department VARCHAR(50),
    batch_year INT
);

-- 📚 Subjects
CREATE TABLE subjects (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    department VARCHAR(50)
);

-- 📝 Exams
CREATE TABLE exams (
    exam_id INT PRIMARY KEY,
    subject_id INT,
    exam_type VARCHAR(20), -- 'Midterm', 'Final', etc.
    exam_date DATE,
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
);

-- 📈 Grades (raw, inconsistent formats)
CREATE TABLE grades (
    grade_id INT PRIMARY KEY,
    student_id INT,
    exam_id INT,
    grade_raw VARCHAR(10),  -- e.g., 'A', '85', 'B+', etc.
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (exam_id) REFERENCES exams(exam_id)
);

-- ✅ Insert OLTP Sample Data

INSERT INTO students VALUES
(1, 'Alice', 'CSE', 2022),
(2, 'Bob', 'ECE', 2021),
(3, 'Charlie', 'CSE', 2022);

INSERT INTO subjects VALUES
(101, 'Data Structures', 'CSE'),
(102, 'Digital Electronics', 'ECE'),
(103, 'Operating Systems', 'CSE');

INSERT INTO exams VALUES
(1001, 101, 'Midterm', '2025-03-10'),
(1002, 101, 'Final', '2025-05-20'),
(1003, 102, 'Final', '2025-05-22'),
(1004, 103, 'Midterm', '2025-03-15');

INSERT INTO grades VALUES
(1, 1, 1001, 'A'),
(2, 1, 1002, '85'),
(3, 2, 1003, 'B+'),
(4, 3, 1004, '75');



-- 📅 dim_time
CREATE TABLE dim_time (
    date_id DATE PRIMARY KEY,
    year INT,
    semester VARCHAR(10)
);

-- 👨‍🎓 dim_student
CREATE TABLE dim_student (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    department VARCHAR(50),
    batch_year INT
);

-- 📚 dim_subject
CREATE TABLE dim_subject (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    department VARCHAR(50)
);

-- 🌟 fact_scores
CREATE TABLE fact_scores (
    grade_id INT PRIMARY KEY,
    student_id INT,
    subject_id INT,
    date_id DATE,
    exam_type VARCHAR(20),
    normalized_score DECIMAL(5,2),
    FOREIGN KEY (student_id) REFERENCES dim_student(student_id),
    FOREIGN KEY (subject_id) REFERENCES dim_subject(subject_id),
    FOREIGN KEY (date_id) REFERENCES dim_time(date_id)
);

-- ======================================
-- 3️⃣ ETL – TRANSFORMATION & LOAD
-- ======================================

-- Load dim_time
INSERT INTO dim_time (date_id, year, semester)
SELECT DISTINCT
    e.exam_date,
    YEAR(e.exam_date),
    CASE 
        WHEN MONTH(e.exam_date) BETWEEN 1 AND 6 THEN 'Spring'
        ELSE 'Fall'
    END
FROM exams e;

-- Load dim_student
INSERT INTO dim_student
SELECT * FROM students;

-- Load dim_subject
INSERT INTO dim_subject
SELECT * FROM subjects;

-- Helper: normalize grades
-- Create temp view for grade mapping
CREATE TEMPORARY TABLE grade_mapping (
    grade_raw VARCHAR(10),
    normalized_score DECIMAL(5,2)
);

INSERT INTO grade_mapping VALUES
('A', 90), ('A-', 85), ('B+', 80), ('B', 75), ('C', 65), ('D', 55), ('F', 40);

-- Load fact_scores with grade normalization
INSERT INTO fact_scores (grade_id, student_id, subject_id, date_id, exam_type, normalized_score)
SELECT 
    g.grade_id,
    g.student_id,
    e.subject_id,
    e.exam_date,
    e.exam_type,
    CASE 
        WHEN g.grade_raw REGEXP '^[0-9]+$' THEN CAST(g.grade_raw AS DECIMAL(5,2))
        ELSE gm.normalized_score
    END
FROM grades g
JOIN exams e ON g.exam_id = e.exam_id
LEFT JOIN grade_mapping gm ON g.grade_raw = gm.grade_raw;
