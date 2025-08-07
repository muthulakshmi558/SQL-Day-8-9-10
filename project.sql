CREATE DATABASE ecommerce_db;

USE ecommerce_db;

-- customer table
CREATE TABLE customers (
	customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(15),
    address TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE categories (
	category_id INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE products (
	product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(100) NOT NULL,
    category_id INT,
    price DECIMAL(10,2) NOT NULL,
    stock INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE orders (
	order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT,
    order_date DATE,
    total_amount DECIMAL (10,2),
    order_status VARCHAR(20) DEFAULT 'pending',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items(
	order_items_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    product_id INT,
    quantity INT NOT NULL,
    price DECIMAL (10,2),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments(
	payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    method VARCHAR(50) NOT NULL,
    payment_status VARCHAR(50) DEFAULT 'completed'
);

CREATE TABLE shipping(
	shipping_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    shipping_address TEXT,
    city VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(50),
    shipped_date DATETIME,
    delivery_date DATETIME,
    delivery_status VARCHAR(50) DEFAULT 'NOT Shipped',
    FOREIGN KEY (order_id) REFERENCES orders (order_id)

);

CREATE TABLE coupens(
	coupen_id INT PRIMARY KEY AUTO_INCREMENT,
    code VARCHAR(50) UNIQUE NOT NULL,
    discount_percent DECIMAL(10,2),
    start_date DATE,
    end_date DATE,
    coupen_status VARCHAR(20) DEFAULT 'Active'
);

INSERT INTO customers (name, email, phone, address) VALUES
('Arun Kumar', 'arun@example.com', '9876543210', 'Chennai, Tamil Nadu'),
('Priya Sharma', 'priya@example.com', '9876501234', 'Bengaluru, Karnataka'),
('Karthik Raj', 'karthik@example.com', '9876512345', 'Hyderabad, Telangana'),
('Anjali Mehta', 'anjali@example.com', '9876523456', 'Pune, Maharashtra'),
('Vijay Singh', 'vijay@example.com', '9876534567', 'Delhi'),
('Sneha Nair', 'sneha@example.com', '9876545678', 'Kochi, Kerala'),
('Rahul Verma', 'rahul@example.com', '9876556789', 'Jaipur, Rajasthan'),
('Divya Reddy', 'divya@example.com', '9876567890', 'Visakhapatnam, Andhra Pradesh'),
('Ravi Teja', 'ravi@example.com', '9876578901', 'Lucknow, Uttar Pradesh'),
('Shreya Kapoor', 'shreya@example.com', '9876589012', 'Bhopal, Madhya Pradesh'),
('Manish Gupta', 'manish@example.com', '9876590123', 'Patna, Bihar'),
('Aishwarya Iyer', 'aishwarya@example.com', '9876601234', 'Chennai, Tamil Nadu'),
('Deepak Joshi', 'deepak@example.com', '9876612345', 'Dehradun, Uttarakhand'),
('Neha Pandey', 'neha@example.com', '9876623456', 'Nagpur, Maharashtra'),
('Sanjay Rao', 'sanjay@example.com', '9876634567', 'Bengaluru, Karnataka'),
('Pooja Desai', 'pooja@example.com', '9876645678', 'Surat, Gujarat'),
('Amit Malhotra', 'amit@example.com', '9876656789', 'Chandigarh'),
('Kiran Kumar', 'kiran@example.com', '9876667890', 'Coimbatore, Tamil Nadu'),
('Meera Thomas', 'meera@example.com', '9876678901', 'Trivandrum, Kerala'),
('Gaurav Sinha', 'gaurav@example.com', '9876689012', 'Ranchi, Jharkhand');


INSERT INTO categories (category_name) VALUES
('Electronics'),
('Clothing'),
('Home Appliances'),
('Books'),
('Sports'),
('Beauty & Personal Care'),
('Toys & Games'),
('Furniture'),
('Grocery'),
('Jewellery'),
('Automotive'),
('Pet Supplies'),
('Music Instruments'),
('Footwear'),
('Mobile Accessories'),
('Stationery'),
('Gardening'),
('Health & Wellness'),
('Kitchenware'),
('Travel Accessories');


INSERT INTO products (product_name, category_id, price, stock) VALUES
('Smartphone XYZ', 1, 15000.00, 50),
('Laptop Pro', 1, 55000.00, 20),
('Bluetooth Headphones', 1, 2000.00, 100),
('Men T-Shirt', 2, 500.00, 200),
('Women Dress', 2, 1200.00, 150),
('Microwave Oven', 3, 8000.00, 30),
('Refrigerator', 3, 25000.00, 15),
('Fiction Novel', 4, 300.00, 80),
('Cricket Bat', 5, 1500.00, 60),
('Football', 5, 900.00, 70),
('Face Cream', 6, 250.00, 90),
('Toy Car', 7, 350.00, 120),
('Wooden Chair', 8, 4000.00, 40),
('Rice 10kg', 9, 600.00, 100),
('Gold Necklace', 10, 75000.00, 10),
('Car Tyre', 11, 4500.00, 25),
('Dog Food', 12, 800.00, 60),
('Guitar', 13, 7000.00, 15),
('Sports Shoes', 14, 2500.00, 80),
('Power Bank', 15, 1500.00, 50);


INSERT INTO orders (customer_id, order_date, total_amount, order_status) VALUES
(1, '2025-07-15', 17000.00, 'pending'),
(2, '2025-07-16', 500.00, 'completed'),
(3, '2025-07-17', 25000.00, 'shipped'),
(4, '2025-07-18', 900.00, 'delivered'),
(5, '2025-07-19', 8000.00, 'pending'),
(6, '2025-07-20', 1200.00, 'pending'),
(7, '2025-07-21', 350.00, 'completed'),
(8, '2025-07-22', 4000.00, 'shipped'),
(9, '2025-07-23', 600.00, 'completed'),
(10, '2025-07-24', 75000.00, 'pending'),
(11, '2025-07-25', 4500.00, 'delivered'),
(12, '2025-07-26', 800.00, 'completed'),
(13, '2025-07-27', 7000.00, 'pending'),
(14, '2025-07-28', 2500.00, 'shipped'),
(15, '2025-07-29', 1500.00, 'completed'),
(16, '2025-07-30', 15000.00, 'pending'),
(17, '2025-07-31', 55000.00, 'pending'),
(18, '2025-08-01', 1000.00, 'shipped'),
(19, '2025-08-02', 450.00, 'completed'),
(20, '2025-08-03', 25000.00, 'delivered');

INSERT INTO order_items (order_id, product_id, quantity, price) VALUES
(1, 1, 1, 15000.00),
(1, 3, 1, 2000.00),
(2, 4, 1, 500.00),
(3, 7, 1, 25000.00),
(4, 10, 1, 900.00),
(5, 6, 1, 8000.00),
(6, 5, 1, 1200.00),
(7, 12, 1, 350.00),
(8, 13, 1, 4000.00),
(9, 14, 1, 600.00),
(10, 15, 1, 75000.00),
(11, 16, 1, 4500.00),
(12, 17, 1, 800.00),
(13, 18, 1, 7000.00),
(14, 19, 1, 2500.00),
(15, 9, 1, 1500.00),
(16, 1, 1, 15000.00),
(17, 2, 1, 55000.00),
(18, 11, 4, 1000.00),
(19, 8, 1, 450.00);

INSERT INTO payments (order_id, amount, method, payment_status) VALUES
(1, 17000.00, 'Credit Card', 'completed'),
(2, 500.00, 'UPI', 'completed'),
(3, 25000.00, 'Net Banking', 'completed'),
(4, 900.00, 'Debit Card', 'completed'),
(5, 8000.00, 'UPI', 'pending'),
(6, 1200.00, 'Credit Card', 'completed'),
(7, 350.00, 'UPI', 'completed'),
(8, 4000.00, 'Net Banking', 'completed'),
(9, 600.00, 'UPI', 'completed'),
(10, 75000.00, 'Credit Card', 'pending'),
(11, 4500.00, 'Debit Card', 'completed'),
(12, 800.00, 'UPI', 'completed'),
(13, 7000.00, 'Credit Card', 'completed'),
(14, 2500.00, 'UPI', 'completed'),
(15, 1500.00, 'Debit Card', 'completed'),
(16, 15000.00, 'Credit Card', 'pending'),
(17, 55000.00, 'Net Banking', 'completed'),
(18, 1000.00, 'UPI', 'completed'),
(19, 450.00, 'UPI', 'completed'),
(20, 25000.00, 'Credit Card', 'completed');

INSERT INTO shipping (order_id, shipping_address, city, postal_code, country, shipped_date, delivery_date, delivery_status) VALUES
(1, 'No.12, Anna Nagar', 'Chennai', '600040', 'India', '2025-07-16 10:00:00', NULL, 'Not Shipped'),
(2, 'No.5, MG Road', 'Bengaluru', '560001', 'India', '2025-07-17 12:00:00', '2025-07-19 15:00:00', 'Delivered'),
(3, 'Plot 8, Jubilee Hills', 'Hyderabad', '500033', 'India', '2025-07-18 09:30:00', NULL, 'Shipped'),
(4, 'Flat 23, FC Road', 'Pune', '411004', 'India', '2025-07-19 14:00:00', '2025-07-20 11:00:00', 'Delivered'),
(5, 'House 45, Karol Bagh', 'Delhi', '110005', 'India', NULL, NULL, 'Not Shipped'),
(6, '12B, Marine Drive', 'Kochi', '682001', 'India', NULL, NULL, 'Not Shipped'),
(7, 'Sector 15, Jaipur', 'Jaipur', '302001', 'India', '2025-07-22 09:00:00', '2025-07-24 17:00:00', 'Delivered'),
(8, 'Beach Road', 'Visakhapatnam', '530001', 'India', '2025-07-23 10:00:00', NULL, 'Shipped'),
(9, 'Gomti Nagar', 'Lucknow', '226010', 'India', '2025-07-24 13:00:00', '2025-07-26 16:00:00', 'Delivered'),
(10, 'Sector 17', 'Chandigarh', '160017', 'India', NULL, NULL, 'Not Shipped'),
(11, 'Race Course', 'Dehradun', '248001', 'India', '2025-07-26 10:00:00', '2025-07-28 14:00:00', 'Delivered'),
(12, 'MG Road', 'Nagpur', '440001', 'India', '2025-07-27 12:30:00', '2025-07-29 15:00:00', 'Delivered'),
(13, 'Commercial Street', 'Bengaluru', '560002', 'India', NULL, NULL, 'Not Shipped'),
(14, 'Ring Road', 'Surat', '395003', 'India', '2025-07-29 09:15:00', NULL, 'Shipped'),
(15, 'Sector 45', 'Gurgaon', '122001', 'India', '2025-07-30 11:00:00', '2025-08-01 10:00:00', 'Delivered'),
(16, 'RS Puram', 'Coimbatore', '641002', 'India', NULL, NULL, 'Not Shipped'),
(17, 'MG Road', 'Pune', '411001', 'India', '2025-08-01 10:00:00', NULL, 'Shipped'),
(18, 'Marine Drive', 'Mumbai', '400001', 'India', '2025-08-02 14:00:00', '2025-08-04 12:00:00', 'Delivered'),
(19, 'Sector 9', 'Ranchi', '834001', 'India', '2025-08-03 09:00:00', '2025-08-05 13:00:00', 'Delivered'),
(20, 'Park Street', 'Kolkata', '700016', 'India', NULL, NULL, 'Not Shipped');

INSERT INTO coupens (code, discount_percent, start_date, end_date, coupen_status) VALUES
('NEWUSER10', 10.00, '2025-07-01', '2025-07-31', 'Active'),
('FESTIVE20', 20.00, '2025-12-01', '2025-12-31', 'Active'),
('SUMMER15', 15.00, '2025-04-01', '2025-04-30', 'Expired'),
('WINTER25', 25.00, '2025-01-01', '2025-01-15', 'Expired'),
('FLASH5', 5.00, '2025-08-01', '2025-08-05', 'Active'),
('WELCOME50', 50.00, '2025-07-10', '2025-07-15', 'Expired'),
('SHOPMORE30', 30.00, '2025-09-01', '2025-09-15', 'Active'),
('DIWALI40', 40.00, '2025-11-01', '2025-11-10', 'Active'),
('CHRISTMAS35', 35.00, '2025-12-20', '2025-12-26', 'Active'),
('WEEKEND10', 10.00, '2025-08-10', '2025-08-12', 'Active'),
('BIGSALE15', 15.00, '2025-10-01', '2025-10-05', 'Active'),
('CLEARANCE50', 50.00, '2025-09-15', '2025-09-20', 'Active'),
('BIRTHDAY25', 25.00, '2025-08-15', '2025-08-17', 'Active'),
('NEWYEAR20', 20.00, '2025-12-30', '2026-01-02', 'Upcoming'),
('FREESHIP', 0.00, '2025-07-01', '2025-07-31', 'Active'),
('LOYALTY5', 5.00, '2025-08-01', '2025-12-31', 'Active'),
('FIRSTORDER', 15.00, '2025-07-01', '2025-12-31', 'Active'),
('MEGADEAL', 45.00, '2025-09-10', '2025-09-12', 'Active'),
('SUPER15', 15.00, '2025-08-20', '2025-08-25', 'Upcoming'),
('FESTFUN20', 20.00, '2025-10-20', '2025-10-25', 'Upcoming');

-- 1. Retrieve Customer Purchase History

SELECT c.name, o.order_id, o.order_date, o.total_amount, o.order_status
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
ORDER BY o.order_date DESC;

-- 2. Top 5 Selling Products

SELECT p.product_name, SUM(oi.quantity) AS total_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_name
ORDER BY total_sold DESC
LIMIT 5;

-- 3. Total Revenue by Month
SELECT DATE_FORMAT(order_date, '%Y-%m') AS month, SUM(total_amount) AS revenue
FROM orders
GROUP BY month
ORDER BY month;

-- 4. List of Orders with Payment Method
SELECT o.order_id, c.name, o.order_date, p.method AS payment_method, p.amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN payments p ON o.order_id = p.order_id;

-- 5. Products That Are Out of Stock
SELECT product_name, stock
FROM products
WHERE stock = 0;

-- 6. Total Orders & Revenue Per Customer

SELECT c.name, COUNT(o.order_id) AS total_orders, SUM(o.total_amount) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.name
ORDER BY total_spent DESC;

-- 7. Shipping Status Summary
SELECT delivery_status, COUNT(*) AS total_orders
FROM shipping
GROUP BY delivery_status;

-- 8. Average Order Value

SELECT AVG(total_amount) AS average_order_value
FROM orders;

-- 9. Category-wise Product Sales

SELECT cat.category_name, SUM(oi.quantity) AS total_quantity_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN categories cat ON p.category_id = cat.category_id
GROUP BY cat.category_name
ORDER BY total_quantity_sold DESC;
