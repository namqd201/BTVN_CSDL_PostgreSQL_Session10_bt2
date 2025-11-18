-- Bảng khách hàng
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    credit_limit NUMERIC(10, 2) NOT NULL
);

-- Bảng đơn hàng
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(id),
    order_amount NUMERIC(10, 2) NOT NULL
);

CREATE OR REPLACE FUNCTION check_credit_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_total_orders NUMERIC(10, 2);
    customer_limit NUMERIC(10, 2);
BEGIN
    -- 1. Lấy tổng giá trị đơn hàng HIỆN TẠI của khách hàng
    SELECT COALESCE(SUM(order_amount), 0)
    INTO current_total_orders
    FROM orders
    WHERE customer_id = NEW.customer_id;

    -- 2. Lấy giới hạn tín dụng của khách hàng
    SELECT credit_limit
    INTO customer_limit
    FROM customers
    WHERE id = NEW.customer_id;

    -- 3. Kiểm tra: Tổng giá trị Đơn hàng hiện tại + Đơn hàng MỚI có vượt quá giới hạn không
    IF (current_total_orders + NEW.order_amount) > customer_limit THEN
        -- Nếu vượt quá, RAISE EXCEPTION và ngăn chặn INSERT
        RAISE EXCEPTION 'Khách hàng có tổng giá trị đơn hàng vượt quá giới hạn tín dụng (Giới hạn: %, Tổng hiện tại: %, Đơn hàng mới: %)', 
            customer_limit, current_total_orders, NEW.order_amount;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_check_credit_limit
BEFORE INSERT ON orders
FOR EACH ROW
EXECUTE FUNCTION check_credit_limit();

INSERT INTO customers (name, credit_limit) VALUES 
('Nguyễn Văn A', 500.00);

SELECT * FROM customers;