-- Simple Tables: Basic columns with primary key
-- These tables demonstrate basic table structures with minimal constraints

-- Disable substitution variable prompting
SET DEFINE OFF

-- Simple table 1: Categories
CREATE TABLE categories (
    category_id NUMBER PRIMARY KEY,
    category_name VARCHAR2(100) NOT NULL,
    description VARCHAR2(500),
    created_date DATE DEFAULT SYSDATE
);

-- Simple table 2: Status lookup table
CREATE TABLE status_lookup (
    status_code VARCHAR2(20) PRIMARY KEY,
    status_description VARCHAR2(200) NOT NULL,
    is_active CHAR(1) DEFAULT 'Y' CHECK (is_active IN ('Y', 'N'))
);

-- Insert sample data into simple tables
INSERT INTO categories (category_id, category_name, description) VALUES (1, 'Electronics', 'Electronic devices and accessories');
INSERT INTO categories (category_id, category_name, description) VALUES (2, 'Clothing', 'Apparel and fashion items');
INSERT INTO categories (category_id, category_name, description) VALUES (3, 'Books', 'Physical and digital books');
INSERT INTO categories (category_id, category_name, description) VALUES (4, 'Home & Garden', 'Home improvement and garden supplies');
INSERT INTO categories (category_id, category_name, description) VALUES (5, 'Sports', 'Sports equipment and accessories');

INSERT INTO status_lookup (status_code, status_description, is_active) VALUES ('ACTIVE', 'Item is currently active', 'Y');
INSERT INTO status_lookup (status_code, status_description, is_active) VALUES ('INACTIVE', 'Item is currently inactive', 'Y');
INSERT INTO status_lookup (status_code, status_description, is_active) VALUES ('PENDING', 'Item is pending approval', 'Y');
INSERT INTO status_lookup (status_code, status_description, is_active) VALUES ('ARCHIVED', 'Item has been archived', 'Y');
INSERT INTO status_lookup (status_code, status_description, is_active) VALUES ('DELETED', 'Item has been soft deleted', 'N');

COMMIT;
