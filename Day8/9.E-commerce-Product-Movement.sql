-- DROP EXISTING TABLES
DROP TABLE IF EXISTS sales;
DROP TABLE IF EXISTS products;

-- PRODUCT MASTER TABLE
CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100)
);

-- SALES TRANSACTIONS TABLE
CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    product_id INT,
    quantity INT,
    sale_date DATE,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- INSERT PRODUCTS
INSERT INTO products (product_id, product_name) VALUES
(1, 'Laptop'),
(2, 'Smartphone'),
(3, 'Headphones'),
(4, 'Smartwatch'),
(5, 'Tablet');

-- INSERT SALES DATA (spanning multiple weeks/months)
INSERT INTO sales (sale_id, product_id, quantity, sale_date) VALUES
(101, 1, 10, '2025-07-01'),
(102, 2, 20, '2025-07-01'),
(103, 3, 15, '2025-07-02'),
(104, 4, 5, '2025-07-03'),
(105, 5, 8, '2025-07-04'),
(106, 1, 7, '2025-07-08'),
(107, 2, 18, '2025-07-09'),
(108, 3, 20, '2025-07-10'),
(109, 5, 4, '2025-07-11'),
(110, 4, 9, '2025-07-12'),
(111, 1, 12, '2025-07-18'),
(112, 2, 25, '2025-07-18'),
(113, 3, 18, '2025-07-19'),
(114, 4, 6, '2025-07-20'),
(115, 5, 10, '2025-07-21'),
(116, 1, 11, '2025-07-25'),
(117, 2, 22, '2025-07-26'),
(118, 3, 17, '2025-07-26'),
(119, 4, 8, '2025-07-27'),
(120, 5, 9, '2025-07-28');

-- 🔁 CTE: WEEKLY PRODUCT PERFORMANCE
WITH sales_with_periods AS (
    SELECT 
        s.product_id,
        p.product_name,
        s.quantity,
        s.sale_date,
        DATE_SUB(s.sale_date, INTERVAL WEEKDAY(s.sale_date) DAY) AS week_start,
        DATE_FORMAT(s.sale_date, '%Y-%m-01') AS month_start
    FROM sales s
    JOIN products p ON s.product_id = p.product_id
),

weekly_sales AS (
    SELECT 
        week_start,
        product_id,
        product_name,
        SUM(quantity) AS total_weekly_sales
    FROM sales_with_periods
    GROUP BY week_start, product_id, product_name
),

weekly_ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY week_start ORDER BY total_weekly_sales DESC) AS rank_position,
        DENSE_RANK() OVER (PARTITION BY week_start ORDER BY total_weekly_sales DESC) AS dense_rank_position,
        LAG(RANK() OVER (PARTITION BY week_start ORDER BY total_weekly_sales DESC)) OVER (
            PARTITION BY product_id ORDER BY week_start
        ) AS previous_week_rank
    FROM weekly_sales
)

-- 📈 FINAL REPORT
SELECT 
    week_start,
    product_id,
    product_name,
    total_weekly_sales,
    rank_position,
    dense_rank_position,
    previous_week_rank,
    CASE 
        WHEN previous_week_rank IS NULL THEN '🆕 New Entry'
        WHEN rank_position < previous_week_rank THEN '⬆ Up'
        WHEN rank_position > previous_week_rank THEN '⬇ Down'
        ELSE '➡ No Change'
    END AS movement
FROM weekly_ranked
ORDER BY week_start, rank_position;
