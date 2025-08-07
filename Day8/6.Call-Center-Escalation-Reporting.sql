-- 1. Base Tables

CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    role VARCHAR(50), -- 'Agent', 'Supervisor', 'Manager'
    reports_to INT
);

CREATE TABLE support_tickets (
    ticket_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    assigned_to INT,
    issue TEXT,
    created_at DATETIME,
    resolved_at DATETIME,
    escalation_level INT
);

-- 2. Sample Data

-- Employees
INSERT INTO employees VALUES
(1, 'Alice', 'Manager', NULL),
(2, 'Bob', 'Supervisor', 1),
(3, 'Charlie', 'Agent', 2),
(4, 'David', 'Agent', 2),
(5, 'Eva', 'Supervisor', 1),
(6, 'Frank', 'Agent', 5);

-- Tickets
INSERT INTO support_tickets VALUES
(101, 'John Doe', 3, 'Login issue', '2024-08-01 09:00:00', '2024-08-01 09:30:00', 0),
(102, 'Jane Smith', 3, 'Payment failed', '2024-08-01 10:00:00', '2024-08-01 11:00:00', 1),
(103, 'Mark Lee', 4, 'App crash', '2024-08-01 10:15:00', '2024-08-01 10:45:00', 0),
(104, 'Anna Kim', 4, 'Data loss', '2024-08-01 11:00:00', '2024-08-01 12:30:00', 2),
(105, 'Tom Hanks', 6, 'UI bug', '2024-08-01 13:00:00', '2024-08-01 13:15:00', 0),
(106, 'Emma Watson', 6, 'Billing error', '2024-08-01 14:00:00', '2024-08-01 14:50:00', 2);

-- 3. CTEs and Analysis

-- A. Recursive CTE: Escalation Chain
WITH RECURSIVE EscalationChain AS (
    SELECT
        emp_id,
        emp_name,
        role,
        reports_to,
        CAST(emp_name AS VARCHAR(500)) AS chain
    FROM employees
    WHERE reports_to IS NULL

    UNION ALL

    SELECT
        e.emp_id,
        e.emp_name,
        e.role,
        e.reports_to,
        CONCAT(ec.chain, ' → ', e.emp_name)
    FROM employees e
    JOIN EscalationChain ec ON e.reports_to = ec.emp_id
)

-- B. ROW_NUMBER(): Order of support interactions per agent
, InteractionOrder AS (
    SELECT
        st.ticket_id,
        st.customer_name,
        st.assigned_to,
        e.emp_name AS agent_name,
        st.created_at,
        ROW_NUMBER() OVER (PARTITION BY st.assigned_to ORDER BY st.created_at) AS interaction_number
    FROM support_tickets st
    JOIN employees e ON st.assigned_to = e.emp_id
)

-- C. RANK(): Most Escalated Agents
, EscalationCount AS (
    SELECT
        e.emp_name,
        COUNT(*) AS total_escalations,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS escalation_rank
    FROM support_tickets st
    JOIN employees e ON st.assigned_to = e.emp_id
    WHERE st.escalation_level > 0
    GROUP BY e.emp_name
)

-- D. LAG(): Resolution time comparison per agent
, ResolutionTime AS (
    SELECT
        st.ticket_id,
        e.emp_name,
        st.created_at,
        st.resolved_at,
        DATEDIFF(MINUTE, st.created_at, st.resolved_at) AS resolution_time,
        LAG(DATEDIFF(MINUTE, st.created_at, st.resolved_at)) OVER (
            PARTITION BY st.assigned_to ORDER BY st.created_at
        ) AS previous_resolution_time
    FROM support_tickets st
    JOIN employees e ON st.assigned_to = e.emp_id
)

-- 4. Final Outputs

-- A. Escalation Chain
SELECT * FROM EscalationChain ORDER BY chain;

-- B. Support Interaction Order
SELECT * FROM InteractionOrder ORDER BY assigned_to, interaction_number;

-- C. Most Escalated Agents
SELECT * FROM EscalationCount ORDER BY escalation_rank;

-- D. Resolution Time Comparison
SELECT * FROM ResolutionTime ORDER BY emp_name, created_at;
