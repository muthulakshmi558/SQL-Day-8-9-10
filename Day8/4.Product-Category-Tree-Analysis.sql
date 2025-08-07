-- 1. Base Tables

CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100),
    parent_id INT
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_id INT,
    available BOOLEAN,
    created_at DATE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

-- 2. Sample Data

-- Category Hierarchy:
-- Electronics
-- └── Phones
--     └── Smartphones
-- └── Laptops
-- └── Accessories
--     └── Chargers

INSERT INTO categories VALUES
(1, 'Electronics', NULL),
(2, 'Phones', 1),
(3, 'Smartphones', 2),
(4, 'Laptops', 1),
(5, 'Accessories', 1),
(6, 'Chargers', 5);

-- Products
INSERT INTO products VALUES
(1, 'iPhone 15', 3, TRUE, '2024-01-10'),
(2, 'Galaxy S23', 3, TRUE, '2024-02-15'),
(3, 'MacBook Air', 4, TRUE, '2023-11-01'),
(4, 'Dell XPS 13', 4, FALSE, '2024-03-01'),
(5, 'USB-C Charger', 6, TRUE, '2024-04-10'),
(6, 'Lightning Cable', 6, FALSE, '2024-04-15'),
(7, 'Basic Phone', 2, TRUE, '2023-12-01'),
(8, 'Wireless Mouse', 5, TRUE, '2024-05-20');

-- 3. CTEs and Analysis

-- A. Recursive CTE: Category Tree
WITH RECURSIVE CategoryTree AS (
    SELECT
        category_id,
        category_name,
        parent_id,
        CAST(category_name AS VARCHAR(500)) AS full_path,
        1 AS level
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        c.category_name,
        c.parent_id,
        CONCAT(ct.full_path, ' → ', c.category_name),
        ct.level + 1
    FROM categories c
    JOIN CategoryTree ct ON c.parent_id = ct.category_id
)

-- B. Product Count per Category (including ranking)
, ProductCount AS (
    SELECT
        c.category_id,
        c.category_name,
        COUNT(p.product_id) AS total_products,
        RANK() OVER (ORDER BY COUNT(p.product_id) DESC) AS product_rank
    FROM categories c
    LEFT JOIN products p ON c.category_id = p.category_id
    GROUP BY c.category_id, c.category_name
)

-- C. Category Movement Over Time (LEAD/LAG on first product per category)
, CategoryTime AS (
    SELECT
        category_id,
        MIN(created_at) AS first_product_date
    FROM products
    GROUP BY category_id
)
, CategoryMovement AS (
    SELECT
        ct.category_id,
        c.category_name,
        ct.first_product_date,
        LAG(ct.first_product_date) OVER (ORDER BY ct.first_product_date) AS prev_cat_entry,
        LEAD(ct.first_product_date) OVER (ORDER BY ct.first_product_date) AS next_cat_entry
    FROM CategoryTime ct
    JOIN categories c ON ct.category_id = c.category_id
)

-- D. Product Availability Report
, ProductAvailability AS (
    SELECT
        c.category_name,
        COUNT(CASE WHEN p.available THEN 1 END) AS available_count,
        COUNT(CASE WHEN NOT p.available THEN 1 END) AS unavailable_count
    FROM categories c
    LEFT JOIN products p ON c.category_id = p.category_id
    GROUP BY c.category_name
)

-- 4. Final SELECTs

-- A. Full Category Tree
SELECT * FROM CategoryTree ORDER BY full_path;

-- B. Product Count & Rank
SELECT * FROM ProductCount ORDER BY product_rank;

-- C. Category Movement Over Time
SELECT * FROM CategoryMovement ORDER BY first_product_date;

-- D. Product Availability Summary
SELECT * FROM ProductAvailability ORDER BY category_name;
