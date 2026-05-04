SET search_path TO retail, public;

SELECT COUNT(*) AS history_rows_before FROM product_history WHERE product_id = 10;

UPDATE product SET price = price + 0.01 WHERE product_id = 10;

SELECT * FROM product_history WHERE product_id = 10 ORDER BY history_id DESC LIMIT 3;

SELECT
    pm.order_id,
    pm.amount AS amount_in_payment,
    order_sum_by_lines(pm.order_id) AS sum_by_lines
FROM payment pm
WHERE pm.order_id = 5;

CALL sync_payment_with_lines(5);

SELECT
    pm.order_id,
    pm.amount,
    order_sum_by_lines(pm.order_id) AS sum_by_lines
FROM payment pm
WHERE pm.order_id = 5;

DO $$
DECLARE
    new_oid INTEGER;
BEGIN
    INSERT INTO orders (order_date, customer_id, employee_id)
    VALUES (CURRENT_DATE, 1, 1)
    RETURNING order_id INTO new_oid;

    INSERT INTO order_item (order_id, product_id, quantity)
    VALUES (new_oid, 1, 1);

    BEGIN
        INSERT INTO payment (order_id, amount, status)
        VALUES (new_oid, 1.00, 'paid');
    EXCEPTION
        WHEN OTHERS THEN
            PERFORM 1;
    END;

    INSERT INTO payment (order_id, amount, status)
    VALUES (new_oid, order_sum_by_lines(new_oid), 'paid');
END $$;
