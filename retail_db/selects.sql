SET search_path TO retail, public;

SELECT customer_id, name, email FROM customer ORDER BY name;

SELECT product_id, name, price, brand FROM product WHERE price > 5000 ORDER BY price DESC;

SELECT p.payment_id, o.order_id, p.amount, p.status
FROM payment p
JOIN orders o ON o.order_id = p.order_id
WHERE p.status = 'unpaid';

SELECT
    o.order_id,
    o.order_date,
    c.name AS customer_name,
    e.name AS employee_name
FROM orders o
JOIN customer c ON c.customer_id = o.customer_id
JOIN employee e ON e.employee_id = o.employee_id
ORDER BY o.order_date;

SELECT
    o.order_id,
    o.order_date,
    pr.name AS product_name,
    oi.quantity,
    pr.price,
    oi.quantity * pr.price AS line_total
FROM orders o
JOIN order_item oi ON oi.order_id = o.order_id
JOIN product pr ON pr.product_id = oi.product_id
ORDER BY o.order_id, pr.name;

SELECT
    o.order_id,
    o.order_date,
    c.name AS customer_name,
    SUM(oi.quantity * pr.price) AS order_items_sum,
    pay.amount AS payment_amount,
    pay.status AS payment_status
FROM orders o
JOIN customer c ON c.customer_id = o.customer_id
JOIN order_item oi ON oi.order_id = o.order_id
JOIN product pr ON pr.product_id = oi.product_id
LEFT JOIN payment pay ON pay.order_id = o.order_id
GROUP BY o.order_id, o.order_date, c.name, pay.amount, pay.status
ORDER BY o.order_id;

SELECT c.customer_id, c.name, COUNT(o.order_id) AS orders_cnt
FROM customer c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.name
ORDER BY orders_cnt DESC;

SELECT
    cat.name AS category_name,
    SUM(oi.quantity * pr.price) AS revenue_sum
FROM order_item oi
JOIN product pr ON pr.product_id = oi.product_id
JOIN category cat ON cat.category_id = pr.category_id
GROUP BY cat.category_id, cat.name
ORDER BY revenue_sum DESC;

SELECT e.employee_id, e.name, COUNT(o.order_id) AS processed_orders
FROM employee e
LEFT JOIN orders o ON o.employee_id = e.employee_id
GROUP BY e.employee_id, e.name
ORDER BY processed_orders DESC;

SELECT pr.product_id, pr.name, pr.price, cat.name AS category_name
FROM product pr
JOIN category cat ON cat.category_id = pr.category_id
WHERE pr.category_id = (
    SELECT pr2.category_id
    FROM order_item oi
    JOIN product pr2 ON pr2.product_id = oi.product_id
    GROUP BY pr2.category_id
    ORDER BY SUM(oi.quantity * pr2.price) DESC
    LIMIT 1
);

SELECT c.customer_id, c.name
FROM customer c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders o
    WHERE o.order_date >= '2026-03-01' AND o.order_date < '2026-04-01'
);

SELECT
    pr.name,
    COALESCE(t.qty, 0) AS units_sold
FROM product pr
LEFT JOIN (
    SELECT product_id, SUM(quantity) AS qty
    FROM order_item
    GROUP BY product_id
) t ON t.product_id = pr.product_id
ORDER BY units_sold DESC;

SELECT order_date, COUNT(*) AS orders_per_day
FROM orders
GROUP BY order_date
ORDER BY order_date;

SELECT pr.name, sz.name, ps.stock
FROM product_size ps
JOIN product pr ON pr.product_id = ps.product_id
JOIN size sz ON sz.size_id = ps.size_id
ORDER BY pr.name, sz.name;

SELECT DISTINCT pr.product_id, pr.name
FROM product pr
JOIN product_size ps ON ps.product_id = pr.product_id
WHERE ps.stock <= 3
ORDER BY pr.name;

SELECT * FROM v_order_lines ORDER BY order_id, product_name;

SELECT * FROM v_customer_totals ORDER BY payments_sum DESC;

SELECT o.order_id, pm.amount AS paid, order_sum_by_lines(o.order_id) AS by_lines
FROM orders o
JOIN payment pm ON pm.order_id = o.order_id
ORDER BY o.order_id
LIMIT 20;

SELECT cat.name, SUM(oi.quantity) AS total_units
FROM order_item oi
JOIN product pr ON pr.product_id = oi.product_id
JOIN category cat ON cat.category_id = pr.category_id
GROUP BY cat.category_id, cat.name
HAVING SUM(oi.quantity) >= 4
ORDER BY total_units DESC;

SELECT SUM(ps.stock * pr.price) AS inventory_value
FROM product_size ps
JOIN product pr ON pr.product_id = ps.product_id;
