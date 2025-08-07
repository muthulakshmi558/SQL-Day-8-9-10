-- 1. Employee Table

CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    role VARCHAR(50),
    manager_id INT
);

-- 2. Sample Data

-- Structure:
-- CEO → Director → Manager → Employee

INSERT INTO employees VALUES
(1, 'Alice', 'CEO', NULL),
(2, 'Bob', 'Director', 1),
(3, 'Charlie', 'Director', 1),
(4, 'David', 'Manager', 2),
(5, 'Eva', 'Manager', 2),
(6, 'Frank', 'Employee', 4),
(7, 'Grace', 'Employee', 4),
(8, 'Helen', 'Employee', 5),
(9, 'Ian', 'Employee', 5),
(10, 'Jack', 'Manager', 3),
(11, 'Karen', 'Employee', 10);

-- 3. Recursive CTE: Full Org Chart

WITH RECURSIVE OrgChart AS (
    SELECT
        emp_id,
        emp_name,
        role,
        manager_id,
        CAST(emp_name AS VARCHAR(500)) AS path,
        1 AS level
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT
        e.emp_id,
        e.emp_name,
        e.role,
        e.manager_id,
        CONCAT(o.path, ' → ', e.emp_name),
        o.level + 1
    FROM employees e
    JOIN OrgChart o ON e.manager_id = o.emp_id
)

-- 4. ROW_NUMBER(): Order of Direct Reports

, DirectReports AS (
    SELECT
        manager_id,
        emp_id,
        emp_name,
        role,
        ROW_NUMBER() OVER (PARTITION BY manager_id ORDER BY emp_name) AS report_order
    FROM employees
    WHERE manager_id IS NOT NULL
)

-- 5. RANK(): Managers by Number of Subordinates

, ManagerRanks AS (
    SELECT
        m.emp_id AS manager_id,
        m.emp_name AS manager_name,
        COUNT(e.emp_id) AS num_reports,
        RANK() OVER (ORDER BY COUNT(e.emp_id) DESC) AS report_rank
    FROM employees m
    JOIN employees e ON e.manager_id = m.emp_id
    GROUP BY m.emp_id, m.emp_name
)

-- 6. Leadership Changes with LAG()/LEAD()

, LeadershipChanges AS (
    SELECT
        emp_id,
        emp_name,
        role,
        manager_id,
        LAG(manager_id) OVER (ORDER BY emp_id) AS prev_manager,
        LEAD(manager_id) OVER (ORDER BY emp_id) AS next_manager
    FROM employees
)

-- 7. Final Output

-- A. Full Org Chart
SELECT * FROM OrgChart ORDER BY path;

-- B. Direct Report Order
SELECT * FROM DirectReports ORDER BY manager_id, report_order;

-- C. Manager Ranking
SELECT * FROM ManagerRanks ORDER BY report_rank;

-- D. Leadership Changes
SELECT 
    lc.emp_id,
    lc.emp_name,
    lc.role,
    lc.manager_id,
    e1.emp_name AS prev_manager_name,
    e2.emp_name AS next_manager_name
FROM LeadershipChanges lc
LEFT JOIN employees e1 ON lc.prev_manager = e1.emp_id
LEFT JOIN employees e2 ON lc.next_manager = e2.emp_id
ORDER BY lc.emp_id;
