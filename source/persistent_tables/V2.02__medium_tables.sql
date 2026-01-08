-- Medium Complexity Tables: Tables with foreign keys, indexes, and constraints
-- These tables demonstrate relationships and data integrity constraints

-- Disable substitution variable prompting
SET DEFINE OFF

-- Sequences for auto-incrementing IDs
CREATE SEQUENCE customer_seq START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE product_seq START WITH 5000 INCREMENT BY 1;
CREATE SEQUENCE order_seq START WITH 10000 INCREMENT BY 1;

-- Customers table with various constraints
CREATE TABLE customers (
    customer_id NUMBER DEFAULT customer_seq.NEXTVAL PRIMARY KEY,
    first_name VARCHAR2(50) NOT NULL,
    last_name VARCHAR2(50) NOT NULL,
    email VARCHAR2(100) NOT NULL UNIQUE,
    phone VARCHAR2(20),
    address_line1 VARCHAR2(200),
    address_line2 VARCHAR2(200),
    city VARCHAR2(100),
    state VARCHAR2(50),
    postal_code VARCHAR2(20),
    country VARCHAR2(50) DEFAULT 'USA',
    status_code VARCHAR2(20) DEFAULT 'ACTIVE',
    created_date DATE DEFAULT SYSDATE NOT NULL,
    updated_date DATE,
    CONSTRAINT fk_customer_status FOREIGN KEY (status_code) REFERENCES status_lookup(status_code),
    CONSTRAINT chk_customer_email CHECK (email LIKE '%@%.%')
);

-- Products table with category relationship
CREATE TABLE products (
    product_id NUMBER DEFAULT product_seq.NEXTVAL PRIMARY KEY,
    product_name VARCHAR2(200) NOT NULL,
    product_code VARCHAR2(50) NOT NULL UNIQUE,
    category_id NUMBER NOT NULL,
    unit_price NUMBER(10,2) NOT NULL,
    quantity_in_stock NUMBER DEFAULT 0,
    reorder_level NUMBER DEFAULT 10,
    status_code VARCHAR2(20) DEFAULT 'ACTIVE',
    description CLOB,
    created_date DATE DEFAULT SYSDATE NOT NULL,
    updated_date DATE,
    CONSTRAINT fk_product_category FOREIGN KEY (category_id) REFERENCES categories(category_id),
    CONSTRAINT fk_product_status FOREIGN KEY (status_code) REFERENCES status_lookup(status_code),
    CONSTRAINT chk_product_price CHECK (unit_price >= 0),
    CONSTRAINT chk_product_stock CHECK (quantity_in_stock >= 0)
);

-- Orders table linking customers and products
CREATE TABLE orders (
    order_id NUMBER DEFAULT order_seq.NEXTVAL PRIMARY KEY,
    customer_id NUMBER NOT NULL,
    order_date DATE DEFAULT SYSDATE NOT NULL,
    ship_date DATE,
    status_code VARCHAR2(20) DEFAULT 'PENDING',
    shipping_address VARCHAR2(500),
    total_amount NUMBER(12,2) DEFAULT 0,
    notes VARCHAR2(1000),
    created_date DATE DEFAULT SYSDATE NOT NULL,
    updated_date DATE,
    CONSTRAINT fk_order_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    CONSTRAINT fk_order_status FOREIGN KEY (status_code) REFERENCES status_lookup(status_code),
    CONSTRAINT chk_order_dates CHECK (ship_date IS NULL OR ship_date >= order_date)
);

-- Create indexes for better query performance
-- Note: idx_customers_email and idx_products_code are not needed as UNIQUE constraints create indexes
CREATE INDEX idx_customers_status ON customers(status_code);
CREATE INDEX idx_customers_name ON customers(last_name, first_name);

CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_status ON products(status_code);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_status ON orders(status_code);
CREATE INDEX idx_orders_date ON orders(order_date);

-- Insert sample data into medium complexity tables
INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code) 
VALUES ('John', 'Smith', 'john.smith@email.com', '555-0101', 'New York', 'NY', '10001');
INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code) 
VALUES ('Jane', 'Doe', 'jane.doe@email.com', '555-0102', 'Los Angeles', 'CA', '90001');
INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code) 
VALUES ('Bob', 'Johnson', 'bob.johnson@email.com', '555-0103', 'Chicago', 'IL', '60601');
INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code) 
VALUES ('Alice', 'Williams', 'alice.williams@email.com', '555-0104', 'Houston', 'TX', '77001');
INSERT INTO customers (first_name, last_name, email, phone, city, state, postal_code) 
VALUES ('Charlie', 'Brown', 'charlie.brown@email.com', '555-0105', 'Phoenix', 'AZ', '85001');

INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description) 
VALUES ('Laptop Pro 15', 'ELEC-LP15', 1, 1299.99, 50, 'High-performance laptop with 15-inch display');
INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description) 
VALUES ('Wireless Mouse', 'ELEC-WM01', 1, 29.99, 200, 'Ergonomic wireless mouse with long battery life');
INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description) 
VALUES ('Cotton T-Shirt', 'CLTH-TS01', 2, 19.99, 500, '100% cotton comfortable t-shirt');
INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description) 
VALUES ('Programming Guide', 'BOOK-PG01', 3, 49.99, 100, 'Comprehensive programming guide for beginners');
INSERT INTO products (product_name, product_code, category_id, unit_price, quantity_in_stock, description) 
VALUES ('Garden Tools Set', 'HOME-GT01', 4, 79.99, 75, 'Complete garden tools set with carrying case');

COMMIT;
