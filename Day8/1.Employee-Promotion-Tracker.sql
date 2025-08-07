-- 1. Base Tables
CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    manager_id INT,
    join_date DATE
);

CREATE TABLE promotions (
    promo_id INT PRIMARY KEY,
    emp_id INT,
    role_title VARCHAR(100),
    salary DECIMAL(10,2),
    promotion_date DATE,
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id)
);

-- 2. Sample Data
INSERT INTO employees VALUES
(1, 'Alice', NULL, '2015-01-01'),
(2, 'Bob', 1, '2016-03-15'),
(3, 'Charlie', 1, '2017-06-01'),
(4, 'Diana', 2, '2018-07-20');

INSERT INTO promotions VALUES
(1, 1, 'Analyst', 50000, '2015-01-01'),
(2, 1, 'Senior Analyst', 70000, '2017-01-01'),
(3, 1, 'Lead', 90000, '2019-01-01'),
(4, 2, 'Analyst', 40000, '2016-03-15'),
(5, 2, 'Senior Analyst', 60000, '2018-03-15'),
(6, 3, 'Analyst', 45000, '2017-06-01'),
(7, 3, 'Senior Analyst', 55000, '2020-06-01'),
(8, 4, 'Intern', 30000, '2018-07-20');

-- 3. CTE: Promotion History with Row Numbers and Salary/Role Changes
WITH PromoHistory AS (
    SELECT
        p.emp_id,
        e.emp_name,
        p.role_title,
        p.salary,
        p.promotion_date,
        ROW_NUMBER() OVER (PARTITION BY p.emp_id ORDER BY p.promotion_date) AS rn,
        LEAD(p.salary) OVER (PARTITION BY p.emp_id ORDER BY p.promotion_date) AS next_salary,
        LEAD(p.role_title) OVER (PARTITION BY p.emp_id ORDER BY p.promotion_date) AS next_role,
        LEAD(p.promotion_date) OVER (PARTITION BY p.emp_id ORDER BY p.promotion_date) AS next_promo_date
    FROM promotions p
    JOIN employees e ON p.emp_id = e.emp_id
),

-- 4. CTE: Time Between Promotions
PromoTimeDiff AS (
    SELECT
        emp_id,
        emp_name,
        role_title,
        salary,
        promotion_date,
        next_role,
        next_salary,
        next_promo_date,
        DATEDIFF(day, promotion_date, next_promo_date) AS days_between_promotions
    FROM PromoHistory
    WHERE next_promo_date IS NOT NULL
),

-- 5. CTE: Fastest Promotions using RANK()
FastestPromotions AS (
    SELECT
        emp_id,
        emp_name,
        COUNT(*) AS num_promotions,
        MIN(promotion_date) AS first_promo,
        MAX(promotion_date) AS last_promo,
        DATEDIFF(day, MIN(promotion_date), MAX(promotion_date)) AS total_days,
        RANK() OVER (ORDER BY DATEDIFF(day, MIN(promotion_date), MAX(promotion_date))) AS rank_speed
    FROM promotions p
    JOIN employees e ON p.emp_id = e.emp_id
    GROUP BY p.emp_id, e.emp_name
    HAVING COUNT(*) > 1
),

-- 6. CTE: Recursive Manager Hierarchy
EmpHierarchy AS (
    SELECT
        emp_id,
        emp_name,
        manager_id,
        CAST(emp_name AS VARCHAR(MAX)) AS hierarchy_chain
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT
        e.emp_id,
        e.emp_name,
        e.manager_id,
        CONCAT(h.hierarchy_chain, ' → ', e.emp_name)
    FROM employees e
    JOIN EmpHierarchy h ON e.manager_id = h.emp_id
)

-- 7. Final Selects

-- A. Chronological Promotion History
SELECT * FROM PromoHistory ORDER BY emp_id, rn;

-- B. Time Between Promotions
SELECT * FROM PromoTimeDiff ORDER BY emp_id;

-- C. Fastest Promoted Employees
SELECT * FROM FastestPromotions ORDER BY rank_speed;

-- D. Employee Hierarchy (Manager → Employee Chain)
SELECT * FROM EmpHierarchy ORDER BY emp_id;
