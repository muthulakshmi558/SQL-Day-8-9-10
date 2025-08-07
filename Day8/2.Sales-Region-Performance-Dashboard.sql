
-- CREATE LOCATION HIERARCHY TABLE
CREATE TABLE locations (
    id SERIAL PRIMARY KEY,
    parent_id INT,
    name VARCHAR(100),
    level VARCHAR(10) CHECK (level IN ('region', 'state', 'city'))
);

-- SAMPLE DATA FOR LOCATIONS (region → state → city)
INSERT INTO locations (id, parent_id, name, level) VALUES
-- Regions
(1, NULL, 'North', 'region'),
(2, NULL, 'South', 'region'),

-- States under regions
(3, 1, 'NorthState1', 'state'),
(4, 1, 'NorthState2', 'state'),
(5, 2, 'SouthState1', 'state'),
(6, 2, 'SouthState2', 'state'),

-- Cities under states
(7, 3, 'NorthCity1', 'city'),
(8, 3, 'NorthCity2', 'city'),
(9, 4, 'NorthCity3', 'city'),
(10, 5, 'SouthCity1', 'city'),
(11, 6, 'SouthCity2', 'city');

-- CREATE SALES TABLE
CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    city_id INT REFERENCES locations(id),
    amount DECIMAL(10,2),
    sale_date DATE
);

-- SAMPLE SALES DATA (multiple weeks and months)
INSERT INTO sales (city_id, amount, sale_date) VALUES
(7, 1000, '2025-07-01'),
(7, 1500, '2025-07-08'),
(8, 2000, '2025-07-08'),
(9, 1200, '2025-07-15'),
(10, 1800, '2025-07-15'),
(11, 2200, '2025-07-22'),
(10, 2500, '2025-07-29'),
(8, 2100, '2025-08-05'),
(9, 1600, '2025-08-06'),
(11, 3000, '2025-08-06');

-- RECURSIVE CTE TO EXPAND LOCATION HIERARCHY
WITH RECURSIVE location_hierarchy AS (
    SELECT id, name, parent_id, name AS full_path, level
    FROM locations
    WHERE level = 'region'
    
    UNION ALL
    
    SELECT l.id, l.name, l.parent_id, CONCAT(lh.full_path, ' > ', l.name), l.level
    FROM locations l
    JOIN location_hierarchy lh ON l.parent_id = lh.id
),

-- JOIN SALES WITH CITY, STATE, REGION
sales_enriched AS (
    SELECT 
        s.sale_id,
        s.amount,
        s.sale_date,
        city.name AS city,
        state.name AS state,
        region.name AS region,
        DATE_SUB(DATE(s.sale_date), INTERVAL WEEKDAY(s.sale_date) DAY) AS week_start,
        DATE_FORMAT(s.sale_date, '%Y-%m-01') AS month_start
    FROM sales s
    JOIN locations city ON s.city_id = city.id AND city.level = 'city'
    JOIN locations state ON city.parent_id = state.id AND state.level = 'state'
    JOIN locations region ON state.parent_id = region.id AND region.level = 'region'
),

-- WEEKLY PERFORMANCE CTE
weekly_performance AS (
    SELECT
        region,
        week_start,
        SUM(amount) AS total_weekly_sales,
        RANK() OVER (PARTITION BY week_start ORDER BY SUM(amount) DESC) AS weekly_rank,
        DENSE_RANK() OVER (PARTITION BY week_start ORDER BY SUM(amount) DESC) AS weekly_dense_rank,
        LAG(SUM(amount)) OVER (PARTITION BY region ORDER BY week_start) AS last_week_sales
    FROM sales_enriched
    GROUP BY region, week_start
),

-- MONTHLY PERFORMANCE CTE
monthly_performance AS (
    SELECT
        region,
        month_start,
        SUM(amount) AS total_monthly_sales,
        RANK() OVER (PARTITION BY month_start ORDER BY SUM(amount) DESC) AS monthly_rank
    FROM sales_enriched
    GROUP BY region, month_start
)

-- FINAL REPORT
SELECT 
    wp.region,
    wp.week_start,
    wp.total_weekly_sales,
    wp.last_week_sales,
    (wp.total_weekly_sales - IFNULL(wp.last_week_sales, 0)) AS week_over_week_growth,
    wp.weekly_rank,
    wp.weekly_dense_rank,
    CASE 
        WHEN wp.weekly_rank = 1 THEN '🏆 Top Performer'
        WHEN wp.total_weekly_sales > IFNULL(wp.last_week_sales, 0) THEN '📈 Improved'
        ELSE '📉 Declined'
    END AS performance_flag
FROM weekly_performance wp
ORDER BY wp.week_start, wp.weekly_rank;
