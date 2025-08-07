-- DROP TABLES IF EXIST
DROP TABLE IF EXISTS student_courses;
DROP TABLE IF EXISTS courses;

-- COURSE TABLE WITH PREREQUISITES
CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100),
    prerequisite_id INT,
    type ENUM('required', 'elective') NOT NULL
);

-- SAMPLE COURSE DATA
INSERT INTO courses (course_id, course_name, prerequisite_id, type) VALUES
(1, 'Intro to Programming', NULL, 'required'),
(2, 'Data Structures', 1, 'required'),
(3, 'Algorithms', 2, 'required'),
(4, 'Databases', 2, 'elective'),
(5, 'Web Development', 1, 'elective'),
(6, 'Advanced Algorithms', 3, 'required'),
(7, 'Machine Learning', 3, 'elective'),
(8, 'AI Capstone', 7, 'elective');

-- STUDENT COURSE ENROLLMENT TABLE
CREATE TABLE student_courses (
    student_id INT,
    course_id INT,
    completion_date DATE,
    PRIMARY KEY (student_id, course_id)
);

-- SAMPLE STUDENT PROGRESS DATA
INSERT INTO student_courses (student_id, course_id, completion_date) VALUES
(101, 1, '2025-07-01'),
(101, 2, '2025-07-10'),
(101, 3, '2025-07-20'),
(101, 6, '2025-08-01'),

(102, 1, '2025-07-05'),
(102, 2, '2025-07-15'),
(102, 5, '2025-07-25'),

(103, 1, '2025-06-20'),
(103, 5, '2025-06-30'),
(103, 4, '2025-07-05');

-- 🔁 RECURSIVE CTE: COURSE PATHS
WITH RECURSIVE course_paths AS (
    SELECT 
        course_id,
        course_name,
        prerequisite_id,
        type,
        CONCAT(course_name) AS path,
        1 AS depth
    FROM courses
    WHERE prerequisite_id IS NULL

    UNION ALL

    SELECT 
        c.course_id,
        c.course_name,
        c.prerequisite_id,
        c.type,
        CONCAT(cp.path, ' → ', c.course_name),
        cp.depth + 1
    FROM courses c
    JOIN course_paths cp ON c.prerequisite_id = cp.course_id
),

-- 📚 COURSE PRIORITY USING RANK()
course_priority AS (
    SELECT 
        course_id,
        course_name,
        type,
        RANK() OVER (ORDER BY 
            CASE type WHEN 'required' THEN 1 ELSE 2 END
        ) AS priority_rank
    FROM courses
),

-- 👨‍🎓 STUDENT COURSE JOURNEY
student_progress AS (
    SELECT 
        sc.student_id,
        c.course_name,
        sc.completion_date,
        RANK() OVER (PARTITION BY sc.student_id ORDER BY sc.completion_date) AS course_order,
        LEAD(c.course_name) OVER (PARTITION BY sc.student_id ORDER BY sc.completion_date) AS next_recommended_course
    FROM student_courses sc
    JOIN courses c ON sc.course_id = c.course_id
)

-- 🧾 FINAL REPORT
SELECT 
    sp.student_id,
    sp.course_order,
    sp.course_name,
    sp.completion_date,
    sp.next_recommended_course
FROM student_progress sp
ORDER BY sp.student_id, sp.course_order;
