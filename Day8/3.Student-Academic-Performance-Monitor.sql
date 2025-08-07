-- 1. Base Tables

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100)
);

CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100)
);

CREATE TABLE course_prerequisites (
    course_id INT,
    prerequisite_id INT,
    FOREIGN KEY (course_id) REFERENCES courses(course_id),
    FOREIGN KEY (prerequisite_id) REFERENCES courses(course_id)
);

CREATE TABLE grades (
    grade_id INT PRIMARY KEY,
    student_id INT,
    course_id INT,
    semester INT,
    marks INT,
    exam_date DATE,
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);

-- 2. Sample Data

INSERT INTO students VALUES
(1, 'Alice'),
(2, 'Bob'),
(3, 'Charlie');

INSERT INTO courses VALUES
(101, 'Math'),
(102, 'Physics'),
(103, 'Chemistry'),
(104, 'Advanced Math'),
(105, 'Quantum Physics');

-- Prerequisites
INSERT INTO course_prerequisites VALUES
(104, 101),  -- Advanced Math requires Math
(105, 102);  -- Quantum Physics requires Physics

-- Grades (marks out of 100)
INSERT INTO grades VALUES
(1, 1, 101, 1, 85, '2023-01-10'),
(2, 1, 102, 1, 78, '2023-01-12'),
(3, 1, 101, 2, 88, '2023-06-10'),
(4, 2, 101, 1, 92, '2023-01-10'),
(5, 2, 102, 1, 65, '2023-01-12'),
(6, 3, 101, 1, 70, '2023-01-10'),
(7, 3, 102, 1, 80, '2023-01-12'),
(8, 3, 101, 2, 75, '2023-06-10'),
(9, 2, 101, 2, 89, '2023-06-10'),
(10, 1, 103, 2, 90, '2023-06-15');

-- 3. CTEs and Window Functions

-- A. RANK(): Toppers in each subject per semester
WITH RankedScores AS (
    SELECT
        g.student_id,
        s.student_name,
        c.course_name,
        g.semester,
        g.marks,
        RANK() OVER (PARTITION BY g.course_id, g.semester ORDER BY g.marks DESC) AS rank_in_subject
    FROM grades g
    JOIN students s ON g.student_id = s.student_id
    JOIN courses c ON g.course_id = c.course_id
)

-- B. ROW_NUMBER(): Attempt Order per student per subject
, AttemptOrder AS (
    SELECT
        g.student_id,
        s.student_name,
        c.course_name,
        g.semester,
        g.marks,
        ROW_NUMBER() OVER (PARTITION BY g.student_id, g.course_id ORDER BY g.exam_date) AS attempt_number
    FROM grades g
    JOIN students s ON g.student_id = s.student_id
    JOIN courses c ON g.course_id = c.course_id
)

-- C. LEAD & LAG(): Compare previous and next semester marks
, MarkComparison AS (
    SELECT
        g.student_id,
        s.student_name,
        c.course_name,
        g.semester,
        g.marks,
        LAG(marks) OVER (PARTITION BY g.student_id, g.course_id ORDER BY g.semester) AS prev_marks,
        LEAD(marks) OVER (PARTITION BY g.student_id, g.course_id ORDER BY g.semester) AS next_marks
    FROM grades g
    JOIN students s ON g.student_id = s.student_id
    JOIN courses c ON g.course_id = c.course_id
)

-- D. Recursive CTE: Course Prerequisite Chain
, CourseChain AS (
    SELECT
        course_id,
        prerequisite_id,
        CAST(c1.course_name + ' ← ' + c2.course_name AS VARCHAR(MAX)) AS prereq_path
    FROM course_prerequisites cp
    JOIN courses c1 ON cp.course_id = c1.course_id
    JOIN courses c2 ON cp.prerequisite_id = c2.course_id

    UNION ALL

    SELECT
        cp.course_id,
        p.prerequisite_id,
        CAST(c3.course_name + ' ← ' + p.prereq_path AS VARCHAR(MAX))
    FROM course_prerequisites cp
    JOIN CourseChain p ON cp.prerequisite_id = p.course_id
    JOIN courses c3 ON cp.course_id = c3.course_id
)

-- 4. Final Selects

-- A. Toppers
SELECT * FROM RankedScores ORDER BY course_name, semester, rank_in_subject;

-- B. Attempt Order
SELECT * FROM AttemptOrder ORDER BY student_id, course_name, attempt_number;

-- C. Marks Comparison Across Semesters
SELECT * FROM MarkComparison ORDER BY student_id, course_name, semester;

-- D. Prerequisite Chain
SELECT DISTINCT prereq_path FROM CourseChain;
