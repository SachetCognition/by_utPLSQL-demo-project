SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET FEEDBACK ON

PROMPT ================================================================================
PROMPT Cleaning up existing data and generating 1500+ records
PROMPT 90% clean data, 10% intentionally bad data for quality testing
PROMPT ================================================================================

-- Disable triggers temporarily
ALTER TRIGGER trg_update_order_total DISABLE;
ALTER TRIGGER trg_update_inventory DISABLE;
ALTER TRIGGER trg_audit_customers DISABLE;
ALTER TRIGGER trg_customers_updated DISABLE;
ALTER TRIGGER trg_products_updated DISABLE;

-- Clean existing data
DELETE FROM inventory_transactions;
DELETE FROM audit_log;
DELETE FROM order_items;
DELETE FROM orders;
DELETE FROM products;
DELETE FROM customers;
COMMIT;

PROMPT Existing data cleaned up.

-- Re-enable triggers
ALTER TRIGGER trg_update_order_total ENABLE;
ALTER TRIGGER trg_update_inventory ENABLE;
ALTER TRIGGER trg_audit_customers ENABLE;
ALTER TRIGGER trg_customers_updated ENABLE;
ALTER TRIGGER trg_products_updated ENABLE;

PROMPT Triggers re-enabled.

DECLARE
    v_customer_id NUMBER;
    v_product_id NUMBER;
    v_order_id NUMBER;
    TYPE t_varchar IS TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;
    v_first_names t_varchar;
    v_last_names t_varchar;
    v_cities t_varchar;
    v_states t_varchar;
    v_product_names t_varchar;
    v_product_prefixes t_varchar;
    
    v_clean_customers NUMBER := 0;
    v_bad_customers NUMBER := 0;
    v_clean_products NUMBER := 0;
    v_bad_products NUMBER := 0;
    v_clean_orders NUMBER := 0;
    v_bad_orders NUMBER := 0;
    v_clean_order_items NUMBER := 0;
    v_bad_order_items NUMBER := 0;
    
BEGIN
    -- Initialize name arrays
    v_first_names(1) := 'James'; v_first_names(2) := 'Mary'; v_first_names(3) := 'Robert';
    v_first_names(4) := 'Patricia'; v_first_names(5) := 'John'; v_first_names(6) := 'Jennifer';
    v_first_names(7) := 'Michael'; v_first_names(8) := 'Linda'; v_first_names(9) := 'David';
    v_first_names(10) := 'Elizabeth'; v_first_names(11) := 'William'; v_first_names(12) := 'Barbara';
    v_first_names(13) := 'Richard'; v_first_names(14) := 'Susan'; v_first_names(15) := 'Joseph';
    v_first_names(16) := 'Jessica'; v_first_names(17) := 'Thomas'; v_first_names(18) := 'Sarah';
    v_first_names(19) := 'Christopher'; v_first_names(20) := 'Karen';
    
    v_last_names(1) := 'Smith'; v_last_names(2) := 'Johnson'; v_last_names(3) := 'Williams';
    v_last_names(4) := 'Brown'; v_last_names(5) := 'Jones'; v_last_names(6) := 'Garcia';
    v_last_names(7) := 'Miller'; v_last_names(8) := 'Davis'; v_last_names(9) := 'Rodriguez';
    v_last_names(10) := 'Martinez'; v_last_names(11) := 'Hernandez'; v_last_names(12) := 'Lopez';
    v_last_names(13) := 'Gonzalez'; v_last_names(14) := 'Wilson'; v_last_names(15) := 'Anderson';
    v_last_names(16) := 'Thomas'; v_last_names(17) := 'Taylor'; v_last_names(18) := 'Moore';
    v_last_names(19) := 'Jackson'; v_last_names(20) := 'Martin';
    
    v_cities(1) := 'New York'; v_cities(2) := 'Los Angeles'; v_cities(3) := 'Chicago';
    v_cities(4) := 'Houston'; v_cities(5) := 'Phoenix'; v_cities(6) := 'Philadelphia';
    v_cities(7) := 'San Antonio'; v_cities(8) := 'San Diego'; v_cities(9) := 'Dallas';
    v_cities(10) := 'San Jose';
    
    v_states(1) := 'NY'; v_states(2) := 'CA'; v_states(3) := 'IL';
    v_states(4) := 'TX'; v_states(5) := 'AZ'; v_states(6) := 'PA';
    v_states(7) := 'TX'; v_states(8) := 'CA'; v_states(9) := 'TX';
    v_states(10) := 'CA';
    
    v_product_names(1) := 'Laptop'; v_product_names(2) := 'Phone'; v_product_names(3) := 'Tablet';
    v_product_names(4) := 'Monitor'; v_product_names(5) := 'Keyboard'; v_product_names(6) := 'Mouse';
    v_product_names(7) := 'Headphones'; v_product_names(8) := 'Speaker'; v_product_names(9) := 'Camera';
    v_product_names(10) := 'Printer';
    
    v_product_prefixes(1) := 'Pro'; v_product_prefixes(2) := 'Elite'; v_product_prefixes(3) := 'Ultra';
    v_product_prefixes(4) := 'Max'; v_product_prefixes(5) := 'Plus';
    
    DBMS_OUTPUT.PUT_LINE('Starting data generation...');
    
    -- ========================================
    -- CUSTOMERS (200 total: 180 clean, 20 bad)
    -- ========================================
    DBMS_OUTPUT.PUT_LINE('Generating customers...');
    
    -- Clean customers (180)
    FOR i IN 1..180 LOOP
        INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code, status_code)
        VALUES (
            v_first_names(MOD(i-1, 20) + 1),
            v_last_names(MOD(i-1, 20) + 1),
            'customer' || i || '@example.com',
            '555-' || LPAD(TO_CHAR(MOD(i, 10000)), 4, '0'),
            v_cities(MOD(i-1, 10) + 1),
            v_states(MOD(i-1, 10) + 1),
            LPAD(TO_CHAR(10000 + MOD(i, 90000)), 5, '0'),
            'ACTIVE'
        );
        v_clean_customers := v_clean_customers + 1;
    END LOOP;
    
    -- Bad customers: 5 with empty first_name (data quality issue - empty string)
    FOR i IN 1..5 LOOP
        INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code, status_code)
        VALUES (' ', 'EmptyFirstName' || i, 'emptyfirst' || i || '@bad.com', '555-0000', 'Unknown', 'XX', '00000', 'ACTIVE');
        v_bad_customers := v_bad_customers + 1;
    END LOOP;
    
    -- Bad customers: 5 with suspicious/test email patterns (data quality issue)
    FOR i IN 1..5 LOOP
        INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code, status_code)
        VALUES ('Test' || i, 'User', 'test' || i || '@test.com', '000-0000', 'TestCity', 'XX', '00000', 'ACTIVE');
        v_bad_customers := v_bad_customers + 1;
    END LOOP;
    
    -- Bad customers: 5 with special characters in names (data quality issue)
    FOR i IN 1..5 LOOP
        INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code, status_code)
        VALUES ('Bad<Script>' || i, 'Injection''Test', 'special' || i || '@chars.com', '555-0002', 'Unknown', 'XX', '00000', 'ACTIVE');
        v_bad_customers := v_bad_customers + 1;
    END LOOP;
    
    -- Bad customers: 5 with obviously fake data patterns
    FOR i IN 1..5 LOOP
        INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code, status_code)
        VALUES ('AAAA' || i, 'BBBB', 'fake' || i || '@fake.com', '123-4567', 'FakeCity', 'ZZ', '99999', 'ACTIVE');
        v_bad_customers := v_bad_customers + 1;
    END LOOP;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Customers: ' || v_clean_customers || ' clean, ' || v_bad_customers || ' bad');
    
    -- ========================================
    -- PRODUCTS (100 total: 90 clean, 10 bad)
    -- ========================================
    DBMS_OUTPUT.PUT_LINE('Generating products...');
    
    -- Clean products (90)
    FOR i IN 1..90 LOOP
        INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description, status_code)
        VALUES (
            v_product_prefixes(MOD(i-1, 5) + 1) || ' ' || v_product_names(MOD(i-1, 10) + 1) || ' ' || i,
            'PROD-' || LPAD(TO_CHAR(i), 4, '0'),
            MOD(i-1, 5) + 1,
            ROUND(DBMS_RANDOM.VALUE(10, 2000), 2),
            TRUNC(DBMS_RANDOM.VALUE(10, 500)),
            'Product description for item ' || i,
            'ACTIVE'
        );
        v_clean_products := v_clean_products + 1;
    END LOOP;
    
    -- Bad products: 3 with zero price (suspicious pricing)
    FOR i IN 1..3 LOOP
        INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description, status_code)
        VALUES ('Zero Price Product ' || i, 'BAD-ZERO-' || i, 1, 0, 50, 'Product with zero price - suspicious', 'ACTIVE');
        v_bad_products := v_bad_products + 1;
    END LOOP;
    
    -- Bad products: 3 with extremely high prices (outliers)
    FOR i IN 1..3 LOOP
        INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description, status_code)
        VALUES ('Overpriced Product ' || i, 'BAD-HIGH-' || i, 1, 99999999.99, 50, 'Product with unrealistic price', 'ACTIVE');
        v_bad_products := v_bad_products + 1;
    END LOOP;
    
    -- Bad products: 2 with empty/whitespace product_name
    FOR i IN 1..2 LOOP
        INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description, status_code)
        VALUES (' ', 'BAD-EMPTY-' || i, 1, 50.00, 50, 'Product with empty name', 'ACTIVE');
        v_bad_products := v_bad_products + 1;
    END LOOP;
    
    -- Bad products: 2 with zero stock but ACTIVE status (inconsistent)
    FOR i IN 1..2 LOOP
        INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description, status_code)
        VALUES ('Out of Stock Active ' || i, 'BAD-OOS-' || i, 1, 50.00, 0, 'Product with zero stock but active', 'ACTIVE');
        v_bad_products := v_bad_products + 1;
    END LOOP;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Products: ' || v_clean_products || ' clean, ' || v_bad_products || ' bad');
    
    -- Get valid IDs for orders
    SELECT MIN(customer_id) INTO v_customer_id FROM customers WHERE first_name IS NOT NULL AND status_code = 'ACTIVE';
    SELECT MIN(product_id) INTO v_product_id FROM products WHERE product_name IS NOT NULL AND unit_price > 0;
    
    -- ========================================
    -- ORDERS (500 total: 450 clean, 50 bad)
    -- ========================================
    DBMS_OUTPUT.PUT_LINE('Generating orders...');
    
    -- Disable order total trigger for bulk insert
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_order_total DISABLE';
    
    -- Clean orders (450)
    FOR i IN 1..450 LOOP
        SELECT customer_id INTO v_customer_id 
        FROM (SELECT customer_id FROM customers WHERE first_name IS NOT NULL AND status_code = 'ACTIVE' ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        INSERT INTO orders (customer_id, order_date, status_code, shipping_address, total_amount, notes)
        VALUES (
            v_customer_id,
            SYSDATE - TRUNC(DBMS_RANDOM.VALUE(1, 365)),
            CASE MOD(i, 3) WHEN 0 THEN 'ACTIVE' WHEN 1 THEN 'PENDING' ELSE 'ARCHIVED' END,
            'Shipping Address ' || i,
            0,
            'Order notes ' || i
        );
        v_clean_orders := v_clean_orders + 1;
    END LOOP;
    
    -- Bad orders: 15 with very old dates (data quality - stale orders)
    FOR i IN 1..15 LOOP
        SELECT customer_id INTO v_customer_id 
        FROM (SELECT customer_id FROM customers WHERE first_name IS NOT NULL AND status_code = 'ACTIVE' ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        INSERT INTO orders (customer_id, order_date, status_code, shipping_address, total_amount, notes)
        VALUES (v_customer_id, SYSDATE - 1000 - i, 'PENDING', 'Old Address - Stale Order', 0, 'Very old pending order - data quality issue');
        v_bad_orders := v_bad_orders + 1;
    END LOOP;
    
    -- Bad orders: 15 with DELETED status but recent dates (inconsistent)
    FOR i IN 1..15 LOOP
        SELECT customer_id INTO v_customer_id 
        FROM (SELECT customer_id FROM customers WHERE first_name IS NOT NULL ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        INSERT INTO orders (customer_id, order_date, status_code, shipping_address, total_amount, notes)
        VALUES (v_customer_id, SYSDATE - 1, 'DELETED', 'Address - Deleted Recent Order', 0, 'Recently deleted order - suspicious');
        v_bad_orders := v_bad_orders + 1;
    END LOOP;
    
    -- Bad orders: 10 with future order dates (validity issue)
    FOR i IN 1..10 LOOP
        SELECT customer_id INTO v_customer_id 
        FROM (SELECT customer_id FROM customers WHERE first_name IS NOT NULL ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        INSERT INTO orders (customer_id, order_date, status_code, shipping_address, total_amount, notes)
        VALUES (v_customer_id, SYSDATE + 30 + i, 'ACTIVE', 'Future Address', 0, 'Order with future date - data quality issue');
        v_bad_orders := v_bad_orders + 1;
    END LOOP;
    
    -- Bad orders: 10 with empty shipping address (completeness issue)
    FOR i IN 1..10 LOOP
        SELECT customer_id INTO v_customer_id 
        FROM (SELECT customer_id FROM customers WHERE first_name IS NOT NULL ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        INSERT INTO orders (customer_id, order_date, status_code, shipping_address, total_amount, notes)
        VALUES (v_customer_id, SYSDATE - 10, 'ACTIVE', ' ', 0, 'Order with empty shipping address');
        v_bad_orders := v_bad_orders + 1;
    END LOOP;
    
    COMMIT;
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_order_total ENABLE';
    DBMS_OUTPUT.PUT_LINE('Orders: ' || v_clean_orders || ' clean, ' || v_bad_orders || ' bad');
    
    -- ========================================
    -- ORDER_ITEMS (700 total: 630 clean, 70 bad)
    -- ========================================
    DBMS_OUTPUT.PUT_LINE('Generating order items...');
    
    -- Disable triggers for bulk insert
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_order_total DISABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_inventory DISABLE';
    
    -- Clean order items (630)
    FOR i IN 1..630 LOOP
        SELECT order_id INTO v_order_id 
        FROM (SELECT order_id FROM orders WHERE status_code IN ('ACTIVE', 'PENDING', 'ARCHIVED') AND total_amount >= 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        SELECT product_id INTO v_product_id 
        FROM (SELECT product_id FROM products WHERE product_name IS NOT NULL AND unit_price > 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        BEGIN
            INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
            VALUES (
                v_order_id,
                v_product_id,
                TRUNC(DBMS_RANDOM.VALUE(1, 10)),
                ROUND(DBMS_RANDOM.VALUE(10, 500), 2),
                ROUND(DBMS_RANDOM.VALUE(0, 25), 2)
            );
            v_clean_order_items := v_clean_order_items + 1;
        EXCEPTION
            WHEN DUP_VAL_ON_INDEX THEN
                NULL; -- Skip duplicates
        END;
    END LOOP;
    
    -- Bad order items: 20 with extremely high quantity (outlier - suspicious bulk order)
    FOR i IN 1..20 LOOP
        SELECT order_id INTO v_order_id 
        FROM (SELECT order_id FROM orders WHERE status_code IN ('ACTIVE', 'PENDING', 'ARCHIVED') AND total_amount >= 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        SELECT product_id INTO v_product_id 
        FROM (SELECT product_id FROM products WHERE product_name IS NOT NULL AND unit_price > 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        BEGIN
            INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
            VALUES (v_order_id, v_product_id, 99999, 50.00, 0);
            v_bad_order_items := v_bad_order_items + 1;
        EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
        END;
    END LOOP;
    
    -- Bad order items: 20 with 100% discount (suspicious - free items)
    FOR i IN 1..20 LOOP
        SELECT order_id INTO v_order_id 
        FROM (SELECT order_id FROM orders WHERE status_code IN ('ACTIVE', 'PENDING') ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        SELECT product_id INTO v_product_id 
        FROM (SELECT product_id FROM products WHERE product_name IS NOT NULL AND unit_price > 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        BEGIN
            INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
            VALUES (v_order_id, v_product_id, 1, 50.00, 100);
            v_bad_order_items := v_bad_order_items + 1;
        EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
        END;
    END LOOP;
    
    -- Bad order items: 15 with very high discount (suspicious - 99%)
    FOR i IN 1..15 LOOP
        SELECT order_id INTO v_order_id 
        FROM (SELECT order_id FROM orders WHERE status_code IN ('ACTIVE', 'PENDING') ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        SELECT product_id INTO v_product_id 
        FROM (SELECT product_id FROM products WHERE product_name IS NOT NULL AND unit_price > 0 ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        BEGIN
            INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
            VALUES (v_order_id, v_product_id, 1, 50.00, 99);
            v_bad_order_items := v_bad_order_items + 1;
        EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
        END;
    END LOOP;
    
    -- Bad order items: 15 with extremely high unit price (outlier - price mismatch)
    FOR i IN 1..15 LOOP
        SELECT order_id INTO v_order_id 
        FROM (SELECT order_id FROM orders WHERE status_code IN ('ACTIVE', 'PENDING') ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        SELECT product_id INTO v_product_id 
        FROM (SELECT product_id FROM products WHERE product_name IS NOT NULL ORDER BY DBMS_RANDOM.VALUE)
        WHERE ROWNUM = 1;
        
        BEGIN
            INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
            VALUES (v_order_id, v_product_id, 1, 99999999.99, 0);
            v_bad_order_items := v_bad_order_items + 1;
        EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
        END;
    END LOOP;
    
    COMMIT;
    
    -- Re-enable triggers
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_order_total ENABLE';
    EXECUTE IMMEDIATE 'ALTER TRIGGER trg_update_inventory ENABLE';
    
    DBMS_OUTPUT.PUT_LINE('Order Items: ' || v_clean_order_items || ' clean, ' || v_bad_order_items || ' bad');
    
    -- ========================================
    -- Summary
    -- ========================================
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('================================================================================');
    DBMS_OUTPUT.PUT_LINE('DATA GENERATION COMPLETE');
    DBMS_OUTPUT.PUT_LINE('================================================================================');
    DBMS_OUTPUT.PUT_LINE('Total Customers: ' || (v_clean_customers + v_bad_customers) || ' (' || v_clean_customers || ' clean, ' || v_bad_customers || ' bad)');
    DBMS_OUTPUT.PUT_LINE('Total Products: ' || (v_clean_products + v_bad_products) || ' (' || v_clean_products || ' clean, ' || v_bad_products || ' bad)');
    DBMS_OUTPUT.PUT_LINE('Total Orders: ' || (v_clean_orders + v_bad_orders) || ' (' || v_clean_orders || ' clean, ' || v_bad_orders || ' bad)');
    DBMS_OUTPUT.PUT_LINE('Total Order Items: ' || (v_clean_order_items + v_bad_order_items) || ' (' || v_clean_order_items || ' clean, ' || v_bad_order_items || ' bad)');
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('GRAND TOTAL: ' || (v_clean_customers + v_bad_customers + v_clean_products + v_bad_products + v_clean_orders + v_bad_orders + v_clean_order_items + v_bad_order_items) || ' records');
    
END;
/

COMMIT;

PROMPT ================================================================================
PROMPT Data generation completed successfully!
PROMPT ================================================================================
