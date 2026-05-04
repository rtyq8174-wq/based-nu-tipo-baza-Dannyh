SET search_path TO retail, public;

CREATE TABLE IF NOT EXISTS product_history (
    history_id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL,
    old_name VARCHAR(255) NOT NULL,
    old_price NUMERIC(12, 2) NOT NULL,
    old_brand VARCHAR(120) NOT NULL,
    old_category_id INTEGER NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    operation VARCHAR(10) NOT NULL CHECK (operation IN ('UPDATE', 'DELETE'))
);

CREATE INDEX IF NOT EXISTS idx_payment_status ON payment (status);

CREATE INDEX IF NOT EXISTS idx_product_brand ON product (brand);

CREATE INDEX IF NOT EXISTS idx_order_item_product ON order_item (product_id);

CREATE INDEX IF NOT EXISTS idx_product_hist_product ON product_history (product_id);

CREATE INDEX IF NOT EXISTS idx_product_hist_time ON product_history (changed_at);

CREATE OR REPLACE VIEW v_order_lines AS
SELECT
    o.order_id,
    o.order_date,
    c.name AS customer_name,
    e.name AS employee_name,
    p.name AS product_name,
    p.brand AS product_brand,
    oi.quantity,
    oi.quantity * p.price AS line_sum
FROM orders o
JOIN customer c ON c.customer_id = o.customer_id
JOIN employee e ON e.employee_id = o.employee_id
JOIN order_item oi ON oi.order_id = o.order_id
JOIN product p ON p.product_id = oi.product_id;

CREATE OR REPLACE VIEW v_customer_totals AS
SELECT
    c.customer_id,
    c.name AS customer_name,
    COUNT(o.order_id) AS orders_total,
    COALESCE(SUM(pm.amount), 0) AS payments_sum,
    SUM(CASE WHEN pm.status = 'unpaid' THEN 1 ELSE 0 END) AS unpaid_orders_cnt
FROM customer c
LEFT JOIN orders o ON o.customer_id = c.customer_id
LEFT JOIN payment pm ON pm.order_id = o.order_id
GROUP BY c.customer_id, c.name;

CREATE OR REPLACE FUNCTION order_sum_by_lines(p_order_id INTEGER)
RETURNS NUMERIC(12, 2)
LANGUAGE sql
STABLE
AS $$
    SELECT COALESCE(SUM(oi.quantity * p.price), 0)::NUMERIC(12, 2)
    FROM order_item oi
    JOIN product p ON p.product_id = oi.product_id
    WHERE oi.order_id = p_order_id;
$$;

CREATE OR REPLACE PROCEDURE sync_payment_with_lines(IN p_order_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    s NUMERIC(12, 2);
BEGIN
    s := order_sum_by_lines(p_order_id);
    IF s = 0 THEN
        RETURN;
    END IF;
    UPDATE payment
    SET amount = s
    WHERE order_id = p_order_id;
END;
$$;

CREATE OR REPLACE FUNCTION trg_fn_product_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO product_history (
            product_id, old_name, old_price, old_brand, old_category_id, operation
        ) VALUES (
            OLD.product_id, OLD.name, OLD.price, OLD.brand, OLD.category_id, 'DELETE'
        );
        RETURN OLD;
    END IF;
    IF TG_OP = 'UPDATE' THEN
        INSERT INTO product_history (
            product_id, old_name, old_price, old_brand, old_category_id, operation
        ) VALUES (
            OLD.product_id, OLD.name, OLD.price, OLD.brand, OLD.category_id, 'UPDATE'
        );
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_product_history ON product;
CREATE TRIGGER trg_product_history
    BEFORE UPDATE OR DELETE ON product
    FOR EACH ROW
    EXECUTE PROCEDURE trg_fn_product_history();

CREATE OR REPLACE FUNCTION trg_fn_payment_match_lines()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    s NUMERIC(12, 2);
BEGIN
    s := order_sum_by_lines(NEW.order_id);
    IF s = 0 THEN
        RETURN NEW;
    END IF;
    IF ABS(NEW.amount - s) > 0.01 THEN
        RAISE EXCEPTION
            'Сумма оплаты % не равна сумме по строкам % (ожидалось %)',
            NEW.amount, NEW.order_id, s;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_payment_match_lines ON payment;
CREATE TRIGGER trg_payment_match_lines
    BEFORE INSERT ON payment
    FOR EACH ROW
    EXECUTE PROCEDURE trg_fn_payment_match_lines();
