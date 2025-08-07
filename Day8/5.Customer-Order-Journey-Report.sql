-- DROP EXISTING
DROP TABLE IF EXISTS customer_orders;
DROP TABLE IF EXISTS order_states;

-- ORDER STATE HIERARCHY TABLE
CREATE TABLE order_states (
    id INT PRIMARY KEY,
    parent_id INT,
    state_name VARCHAR(50)
);

-- INSERT ORDER STAGE HIERARCHY
INSERT INTO order_states (id, parent_id, state_name) VALUES
(1, NULL, 'Order Placed'),
(2, 1, 'Order Confirmed'),
(3, 2, 'Packed'),
(4, 3, 'Shipped'),
(5, 4, 'Delivered');

-- CUSTOMER ORDER EVENTS TABLE
CREATE TABLE customer_orders (
    order_id INT,
    customer_id INT,
    state_id INT,
    event_time DATETIME
);

-- INSERT SAMPLE CUSTOMER ORDER EVENTS
INSERT INTO customer_orders (order_id, customer_id, state_id, event_time) VALUES
(101, 1, 1, '2025-08-01 10:00:00'),
(101, 1, 2, '2025-08-01 11:00:00'),
(101, 1, 3, '2025-08-01 12:30:00'),
(101, 1, 4, '2025-08-01 14:00:00'),
(101, 1, 5, '2025-08-02 09:00:00'),

(102, 2, 1, '2025-08-01 09:30:00'),
(102, 2, 2, '2025-08-01 10:15:00'),
(102, 2, 3, '2025-08-01 11:30:00'),

(103, 1, 1, '2025-08-03 08:00:00'),
(103, 1, 2, '2025-08-03 09:00:00'),
(103, 1, 3, '2025-08-03 10:00:00'),
(103, 1, 4, '2025-08-03 12:00:00'),
(103, 1, 5, '2025-08-04 08:00:00'),

(104, 3, 1, '2025-08-02 11:00:00'),
(104, 3, 2, '2025-08-02 12:00:00');

-- RECURSIVE CTE FOR FULL STATE PATH (OPTIONAL)
WITH RECURSIVE state_hierarchy AS (
    SELECT id, parent_id, state_name, state_name AS full_path, 1 AS level
    FROM order_states
    WHERE parent_id IS NULL
    
    UNION ALL
    
    SELECT s.id, s.parent_id, s.state_name,
           CONCAT(sh.full_path, ' > ', s.state_name),
           sh.level + 1
    FROM order_states s
    JOIN state_hierarchy sh ON s.parent_id = sh.id
),

-- CUSTOMER ORDER JOURNEY WITH TIME DIFFERENCE
order_journey AS (
    SELECT 
        co.order_id,
        co.customer_id,
        os.state_name,
        co.event_time,
        ROW_NUMBER() OVER (PARTITION BY co.order_id ORDER BY co.event_time) AS step_no,
        LAG(co.event_time) OVER (PARTITION BY co.order_id ORDER BY co.event_time) AS prev_time,
        TIMESTAMPDIFF(MINUTE, 
                      LAG(co.event_time) OVER (PARTITION BY co.order_id ORDER BY co.event_time),
                      co.event_time) AS minutes_since_last_step
    FROM customer_orders co
    JOIN order_states os ON co.state_id = os.id
)

-- FINAL OUTPUT
SELECT 
    oj.order_id,
    oj.customer_id,
    oj.step_no,
    oj.state_name,
    oj.event_time,
    oj.prev_time,
    oj.minutes_since_last_step
FROM order_journey oj
ORDER BY oj.customer_id, oj.order_id, oj.step_no;

-- 🔍 FREQUENT CUSTOMERS BASED ON ORDER COUNT
-- OPTIONAL ANALYSIS
SELECT 
    customer_id,
    COUNT(DISTINCT order_id) AS total_orders,
    RANK() OVER (ORDER BY COUNT(DISTINCT order_id) DESC) AS order_rank
FROM customer_orders
GROUP BY customer_id;
