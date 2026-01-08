-- Complex Tables: Tables with triggers, sequences, and multiple relationships
-- These tables demonstrate advanced database features including audit trails and business logic

-- Disable substitution variable prompting
SET DEFINE OFF

-- Sequences for complex tables
CREATE SEQUENCE order_item_seq START WITH 100000 INCREMENT BY 1;
CREATE SEQUENCE audit_log_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE inventory_txn_seq START WITH 1 INCREMENT BY 1;

-- Order Items table (junction table with additional attributes)
CREATE TABLE order_items (
    order_item_id NUMBER DEFAULT order_item_seq.NEXTVAL PRIMARY KEY,
    order_id NUMBER NOT NULL,
    product_id NUMBER NOT NULL,
    quantity NUMBER NOT NULL,
    unit_price NUMBER(10,2) NOT NULL,
    discount_percent NUMBER(5,2) DEFAULT 0,
    line_total NUMBER(12,2) GENERATED ALWAYS AS (quantity * unit_price * (1 - discount_percent/100)) VIRTUAL,
    created_date DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_orderitem_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_orderitem_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT chk_orderitem_qty CHECK (quantity > 0),
    CONSTRAINT chk_orderitem_price CHECK (unit_price >= 0),
    CONSTRAINT chk_orderitem_discount CHECK (discount_percent >= 0 AND discount_percent <= 100),
    CONSTRAINT uk_order_product UNIQUE (order_id, product_id)
);

-- Audit Log table for tracking all changes
CREATE TABLE audit_log (
    audit_id NUMBER DEFAULT audit_log_seq.NEXTVAL PRIMARY KEY,
    table_name VARCHAR2(100) NOT NULL,
    operation_type VARCHAR2(10) NOT NULL,
    record_id NUMBER,
    old_values CLOB,
    new_values CLOB,
    changed_by VARCHAR2(100) DEFAULT USER,
    changed_date TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    session_id NUMBER DEFAULT SYS_CONTEXT('USERENV', 'SESSIONID'),
    ip_address VARCHAR2(50) DEFAULT SYS_CONTEXT('USERENV', 'IP_ADDRESS'),
    CONSTRAINT chk_audit_operation CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- Inventory Transactions table for tracking stock movements
CREATE TABLE inventory_transactions (
    transaction_id NUMBER DEFAULT inventory_txn_seq.NEXTVAL PRIMARY KEY,
    product_id NUMBER NOT NULL,
    transaction_type VARCHAR2(20) NOT NULL,
    quantity_change NUMBER NOT NULL,
    previous_quantity NUMBER NOT NULL,
    new_quantity NUMBER NOT NULL,
    reference_type VARCHAR2(50),
    reference_id NUMBER,
    notes VARCHAR2(500),
    transaction_date TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    created_by VARCHAR2(100) DEFAULT USER,
    CONSTRAINT fk_invtxn_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT chk_invtxn_type CHECK (transaction_type IN ('SALE', 'PURCHASE', 'ADJUSTMENT', 'RETURN', 'TRANSFER'))
);

-- Create indexes for complex tables
CREATE INDEX idx_orderitems_order ON order_items(order_id);
CREATE INDEX idx_orderitems_product ON order_items(product_id);
CREATE INDEX idx_audit_table ON audit_log(table_name);
CREATE INDEX idx_audit_date ON audit_log(changed_date);
CREATE INDEX idx_audit_record ON audit_log(table_name, record_id);
CREATE INDEX idx_invtxn_product ON inventory_transactions(product_id);
CREATE INDEX idx_invtxn_date ON inventory_transactions(transaction_date);
CREATE INDEX idx_invtxn_type ON inventory_transactions(transaction_type);

-- Compound trigger to update order total when order items change
-- Using compound trigger to avoid mutating table error (ORA-04091)
CREATE OR REPLACE TRIGGER trg_update_order_total
FOR INSERT OR UPDATE OR DELETE ON order_items
COMPOUND TRIGGER
    -- Collection to store affected order IDs
    TYPE t_order_ids IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    g_order_ids t_order_ids;
    g_index PLS_INTEGER := 0;
    
    AFTER EACH ROW IS
    BEGIN
        g_index := g_index + 1;
        IF DELETING THEN
            g_order_ids(g_index) := :OLD.order_id;
        ELSE
            g_order_ids(g_index) := :NEW.order_id;
        END IF;
    END AFTER EACH ROW;
    
    AFTER STATEMENT IS
        v_order_id NUMBER;
    BEGIN
        -- Process all affected orders
        FOR i IN 1..g_index LOOP
            v_order_id := g_order_ids(i);
            UPDATE orders o
            SET total_amount = (
                SELECT NVL(SUM(quantity * unit_price * (1 - discount_percent/100)), 0)
                FROM order_items oi
                WHERE oi.order_id = o.order_id
            ),
            updated_date = SYSDATE
            WHERE order_id = v_order_id;
        END LOOP;
        -- Reset for next statement
        g_order_ids.DELETE;
        g_index := 0;
    END AFTER STATEMENT;
END trg_update_order_total;
/

-- Trigger to update product inventory when order items are added
CREATE OR REPLACE TRIGGER trg_update_inventory
AFTER INSERT OR UPDATE OR DELETE ON order_items
FOR EACH ROW
DECLARE
    v_prev_qty NUMBER;
    v_new_qty NUMBER;
    v_qty_change NUMBER;
BEGIN
    IF INSERTING THEN
        SELECT quantity_in_stock INTO v_prev_qty FROM products WHERE product_id = :NEW.product_id;
        v_qty_change := -:NEW.quantity;
        v_new_qty := v_prev_qty + v_qty_change;
        
        UPDATE products SET quantity_in_stock = v_new_qty, updated_date = SYSDATE 
        WHERE product_id = :NEW.product_id;
        
        INSERT INTO inventory_transactions (product_id, transaction_type, quantity_change, 
            previous_quantity, new_quantity, reference_type, reference_id, notes)
        VALUES (:NEW.product_id, 'SALE', v_qty_change, v_prev_qty, v_new_qty, 
            'ORDER_ITEM', :NEW.order_item_id, 'Stock reduced for order');
            
    ELSIF UPDATING AND :OLD.quantity != :NEW.quantity THEN
        SELECT quantity_in_stock INTO v_prev_qty FROM products WHERE product_id = :NEW.product_id;
        v_qty_change := :OLD.quantity - :NEW.quantity;
        v_new_qty := v_prev_qty + v_qty_change;
        
        UPDATE products SET quantity_in_stock = v_new_qty, updated_date = SYSDATE 
        WHERE product_id = :NEW.product_id;
        
        INSERT INTO inventory_transactions (product_id, transaction_type, quantity_change, 
            previous_quantity, new_quantity, reference_type, reference_id, notes)
        VALUES (:NEW.product_id, 'ADJUSTMENT', v_qty_change, v_prev_qty, v_new_qty, 
            'ORDER_ITEM', :NEW.order_item_id, 'Stock adjusted for order quantity change');
            
    ELSIF DELETING THEN
        SELECT quantity_in_stock INTO v_prev_qty FROM products WHERE product_id = :OLD.product_id;
        v_qty_change := :OLD.quantity;
        v_new_qty := v_prev_qty + v_qty_change;
        
        UPDATE products SET quantity_in_stock = v_new_qty, updated_date = SYSDATE 
        WHERE product_id = :OLD.product_id;
        
        INSERT INTO inventory_transactions (product_id, transaction_type, quantity_change, 
            previous_quantity, new_quantity, reference_type, reference_id, notes)
        VALUES (:OLD.product_id, 'RETURN', v_qty_change, v_prev_qty, v_new_qty, 
            'ORDER_ITEM', :OLD.order_item_id, 'Stock returned for deleted order item');
    END IF;
END;
/

-- Trigger to audit customer changes
CREATE OR REPLACE TRIGGER trg_audit_customers
AFTER INSERT OR UPDATE OR DELETE ON customers
FOR EACH ROW
DECLARE
    v_old_values CLOB;
    v_new_values CLOB;
    v_operation VARCHAR2(10);
    v_record_id NUMBER;
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := :NEW.customer_id;
        v_new_values := 'first_name=' || :NEW.first_name || ', last_name=' || :NEW.last_name || 
                        ', email=' || :NEW.email || ', status=' || :NEW.status_code;
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := :NEW.customer_id;
        v_old_values := 'first_name=' || :OLD.first_name || ', last_name=' || :OLD.last_name || 
                        ', email=' || :OLD.email || ', status=' || :OLD.status_code;
        v_new_values := 'first_name=' || :NEW.first_name || ', last_name=' || :NEW.last_name || 
                        ', email=' || :NEW.email || ', status=' || :NEW.status_code;
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := :OLD.customer_id;
        v_old_values := 'first_name=' || :OLD.first_name || ', last_name=' || :OLD.last_name || 
                        ', email=' || :OLD.email || ', status=' || :OLD.status_code;
    END IF;
    
    INSERT INTO audit_log (table_name, operation_type, record_id, old_values, new_values)
    VALUES ('CUSTOMERS', v_operation, v_record_id, v_old_values, v_new_values);
END;
/

-- Trigger to set updated_date on customers
CREATE OR REPLACE TRIGGER trg_customers_updated
BEFORE UPDATE ON customers
FOR EACH ROW
BEGIN
    :NEW.updated_date := SYSDATE;
END;
/

-- Trigger to set updated_date on products
CREATE OR REPLACE TRIGGER trg_products_updated
BEFORE UPDATE ON products
FOR EACH ROW
BEGIN
    :NEW.updated_date := SYSDATE;
END;
/

-- Insert sample data into complex tables
-- First, create some orders
INSERT INTO orders (customer_id, order_date, status_code, shipping_address, notes)
SELECT customer_id, SYSDATE - 5, 'ACTIVE', address_line1 || ', ' || city || ', ' || state || ' ' || postal_code, 'First order'
FROM customers WHERE email = 'john.smith@email.com';

INSERT INTO orders (customer_id, order_date, status_code, shipping_address, notes)
SELECT customer_id, SYSDATE - 3, 'PENDING', address_line1 || ', ' || city || ', ' || state || ' ' || postal_code, 'Rush delivery requested'
FROM customers WHERE email = 'jane.doe@email.com';

INSERT INTO orders (customer_id, order_date, status_code, shipping_address, notes)
SELECT customer_id, SYSDATE - 1, 'ACTIVE', address_line1 || ', ' || city || ', ' || state || ' ' || postal_code, 'Gift wrapping requested'
FROM customers WHERE email = 'bob.johnson@email.com';

-- Insert order items (triggers will automatically update totals and inventory)
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
SELECT o.order_id, p.product_id, 1, p.unit_price, 0
FROM orders o, products p
WHERE o.notes = 'First order' AND p.product_code = 'ELEC-LP15';

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
SELECT o.order_id, p.product_id, 2, p.unit_price, 10
FROM orders o, products p
WHERE o.notes = 'First order' AND p.product_code = 'ELEC-WM01';

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
SELECT o.order_id, p.product_id, 3, p.unit_price, 5
FROM orders o, products p
WHERE o.notes = 'Rush delivery requested' AND p.product_code = 'CLTH-TS01';

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
SELECT o.order_id, p.product_id, 1, p.unit_price, 0
FROM orders o, products p
WHERE o.notes = 'Rush delivery requested' AND p.product_code = 'BOOK-PG01';

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent)
SELECT o.order_id, p.product_id, 2, p.unit_price, 15
FROM orders o, products p
WHERE o.notes = 'Gift wrapping requested' AND p.product_code = 'HOME-GT01';

COMMIT;
