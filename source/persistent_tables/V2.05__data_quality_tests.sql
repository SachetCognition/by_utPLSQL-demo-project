SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON

PROMPT ================================================================================
PROMPT DATA QUALITY VERIFICATION TESTS
PROMPT Testing 1500+ records with 90% clean data and 10% intentional quality issues
PROMPT ================================================================================

DECLARE
    v_total_issues NUMBER := 0;
    v_test_passed NUMBER := 0;
    v_test_failed NUMBER := 0;
    v_count NUMBER;
    v_expected NUMBER;
    
    PROCEDURE log_test(p_test_name VARCHAR2, p_expected NUMBER, p_actual NUMBER, p_description VARCHAR2) IS
    BEGIN
        IF p_expected = p_actual THEN
            DBMS_OUTPUT.PUT_LINE('PASS: ' || p_test_name || ' - Expected: ' || p_expected || ', Found: ' || p_actual);
            v_test_passed := v_test_passed + 1;
        ELSE
            DBMS_OUTPUT.PUT_LINE('FAIL: ' || p_test_name || ' - Expected: ' || p_expected || ', Found: ' || p_actual || ' - ' || p_description);
            v_test_failed := v_test_failed + 1;
        END IF;
    END;
    
BEGIN
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 1: RECORD COUNT VERIFICATION ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Test total record counts
    SELECT COUNT(*) INTO v_count FROM customers;
    log_test('Total Customers', 200, v_count, 'Should have 200 customers (180 clean + 20 bad)');
    
    SELECT COUNT(*) INTO v_count FROM products;
    log_test('Total Products', 100, v_count, 'Should have 100 products (90 clean + 10 bad)');
    
    SELECT COUNT(*) INTO v_count FROM orders;
    log_test('Total Orders', 500, v_count, 'Should have 500 orders (450 clean + 50 bad)');
    
    SELECT COUNT(*) INTO v_count FROM order_items;
    v_expected := 696; -- 626 clean + 70 bad (some may be skipped due to duplicates)
    IF v_count >= 690 AND v_count <= 700 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: Total Order Items - Expected ~696, Found: ' || v_count);
        v_test_passed := v_test_passed + 1;
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL: Total Order Items - Expected ~696, Found: ' || v_count);
        v_test_failed := v_test_failed + 1;
    END IF;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 2: CUSTOMER DATA QUALITY ISSUES ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Test: Customers with empty/whitespace first_name
    SELECT COUNT(*) INTO v_count FROM customers WHERE TRIM(first_name) IS NULL OR LENGTH(TRIM(first_name)) = 0;
    log_test('Customers with empty first_name', 5, v_count, 'Should have 5 customers with empty first_name');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Customers with test email patterns
    SELECT COUNT(*) INTO v_count FROM customers WHERE email LIKE 'test%@test.com';
    log_test('Customers with test email pattern', 5, v_count, 'Should have 5 customers with test@test.com emails');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Customers with special characters in names
    SELECT COUNT(*) INTO v_count FROM customers WHERE first_name LIKE '%<%' OR first_name LIKE '%>%' OR last_name LIKE '%''%';
    log_test('Customers with special chars in names', 5, v_count, 'Should have 5 customers with special characters');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Customers with fake data patterns (AAAA names)
    SELECT COUNT(*) INTO v_count FROM customers WHERE first_name LIKE 'AAAA%';
    log_test('Customers with fake name patterns', 5, v_count, 'Should have 5 customers with AAAA pattern names');
    v_total_issues := v_total_issues + v_count;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 3: PRODUCT DATA QUALITY ISSUES ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Test: Products with zero price
    SELECT COUNT(*) INTO v_count FROM products WHERE unit_price = 0;
    log_test('Products with zero price', 3, v_count, 'Should have 3 products with zero price');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Products with extremely high prices (outliers)
    SELECT COUNT(*) INTO v_count FROM products WHERE unit_price > 10000000;
    log_test('Products with extreme prices', 3, v_count, 'Should have 3 products with price > 10M');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Products with empty/whitespace name
    SELECT COUNT(*) INTO v_count FROM products WHERE TRIM(product_name) IS NULL OR LENGTH(TRIM(product_name)) = 0;
    log_test('Products with empty name', 2, v_count, 'Should have 2 products with empty name');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Products with zero stock but ACTIVE status
    SELECT COUNT(*) INTO v_count FROM products WHERE quantity_in_stock = 0 AND status_code = 'ACTIVE' AND product_code LIKE 'BAD-OOS%';
    log_test('Products out of stock but active', 2, v_count, 'Should have 2 products with zero stock but active');
    v_total_issues := v_total_issues + v_count;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 4: ORDER DATA QUALITY ISSUES ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Test: Orders with very old dates (stale pending orders)
    SELECT COUNT(*) INTO v_count FROM orders WHERE order_date < SYSDATE - 900 AND status_code = 'PENDING';
    log_test('Stale pending orders (>900 days old)', 15, v_count, 'Should have 15 very old pending orders');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Orders with DELETED status but recent dates
    SELECT COUNT(*) INTO v_count FROM orders WHERE status_code = 'DELETED' AND order_date > SYSDATE - 7;
    log_test('Recently deleted orders', 15, v_count, 'Should have 15 recently deleted orders');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Orders with future dates
    SELECT COUNT(*) INTO v_count FROM orders WHERE order_date > SYSDATE;
    log_test('Orders with future dates', 10, v_count, 'Should have 10 orders with future dates');
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Orders with empty shipping address
    SELECT COUNT(*) INTO v_count FROM orders WHERE TRIM(shipping_address) IS NULL OR LENGTH(TRIM(shipping_address)) = 0;
    log_test('Orders with empty shipping address', 10, v_count, 'Should have 10 orders with empty shipping address');
    v_total_issues := v_total_issues + v_count;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 5: ORDER ITEM DATA QUALITY ISSUES ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Test: Order items with extremely high quantity (outliers)
    SELECT COUNT(*) INTO v_count FROM order_items WHERE quantity > 10000;
    IF v_count >= 15 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: Order items with extreme quantity - Expected >=15, Found: ' || v_count);
        v_test_passed := v_test_passed + 1;
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL: Order items with extreme quantity - Expected >=15, Found: ' || v_count);
        v_test_failed := v_test_failed + 1;
    END IF;
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Order items with 100% discount (free items)
    SELECT COUNT(*) INTO v_count FROM order_items WHERE discount_percent = 100;
    IF v_count >= 15 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: Order items with 100% discount - Expected >=15, Found: ' || v_count);
        v_test_passed := v_test_passed + 1;
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL: Order items with 100% discount - Expected >=15, Found: ' || v_count);
        v_test_failed := v_test_failed + 1;
    END IF;
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Order items with very high discount (99%)
    SELECT COUNT(*) INTO v_count FROM order_items WHERE discount_percent >= 99 AND discount_percent < 100;
    IF v_count >= 10 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: Order items with 99% discount - Expected >=10, Found: ' || v_count);
        v_test_passed := v_test_passed + 1;
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL: Order items with 99% discount - Expected >=10, Found: ' || v_count);
        v_test_failed := v_test_failed + 1;
    END IF;
    v_total_issues := v_total_issues + v_count;
    
    -- Test: Order items with extremely high unit price
    SELECT COUNT(*) INTO v_count FROM order_items WHERE unit_price > 10000000;
    IF v_count >= 10 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: Order items with extreme price - Expected >=10, Found: ' || v_count);
        v_test_passed := v_test_passed + 1;
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL: Order items with extreme price - Expected >=10, Found: ' || v_count);
        v_test_failed := v_test_failed + 1;
    END IF;
    v_total_issues := v_total_issues + v_count;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== SECTION 6: CLEAN DATA VERIFICATION ===');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Verify clean customers (should be 180)
    SELECT COUNT(*) INTO v_count FROM customers 
    WHERE TRIM(first_name) IS NOT NULL 
    AND LENGTH(TRIM(first_name)) > 0
    AND first_name NOT LIKE 'AAAA%'
    AND first_name NOT LIKE 'Test%'
    AND first_name NOT LIKE 'Bad%'
    AND first_name NOT LIKE 'Duplicate%'
    AND first_name NOT LIKE ' ';
    log_test('Clean customers', 180, v_count, 'Should have 180 clean customers');
    
    -- Verify clean products (should be 90)
    SELECT COUNT(*) INTO v_count FROM products 
    WHERE TRIM(product_name) IS NOT NULL 
    AND LENGTH(TRIM(product_name)) > 0
    AND unit_price > 0 
    AND unit_price < 10000000
    AND product_code LIKE 'PROD-%';
    log_test('Clean products', 90, v_count, 'Should have 90 clean products');
    
    -- Verify clean orders (should be 450)
    SELECT COUNT(*) INTO v_count FROM orders 
    WHERE order_date <= SYSDATE 
    AND order_date > SYSDATE - 900
    AND status_code IN ('ACTIVE', 'PENDING', 'ARCHIVED')
    AND TRIM(shipping_address) IS NOT NULL
    AND LENGTH(TRIM(shipping_address)) > 0;
    log_test('Clean orders', 450, v_count, 'Should have 450 clean orders');
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('================================================================================');
    DBMS_OUTPUT.PUT_LINE('DATA QUALITY TEST SUMMARY');
    DBMS_OUTPUT.PUT_LINE('================================================================================');
    DBMS_OUTPUT.PUT_LINE('Tests Passed: ' || v_test_passed);
    DBMS_OUTPUT.PUT_LINE('Tests Failed: ' || v_test_failed);
    DBMS_OUTPUT.PUT_LINE('Total Data Quality Issues Found: ' || v_total_issues);
    DBMS_OUTPUT.PUT_LINE('');
    
    IF v_test_failed = 0 THEN
        DBMS_OUTPUT.PUT_LINE('RESULT: ALL TESTS PASSED - Data quality issues correctly identified!');
    ELSE
        DBMS_OUTPUT.PUT_LINE('RESULT: SOME TESTS FAILED - Review the failed tests above');
    END IF;
    
    DBMS_OUTPUT.PUT_LINE('================================================================================');
    
END;
/

PROMPT ================================================================================
PROMPT DATA QUALITY ISSUE DETAILS
PROMPT ================================================================================

PROMPT
PROMPT === CUSTOMERS WITH DATA QUALITY ISSUES ===
SELECT customer_id, first_name, last_name, email, 
       CASE 
           WHEN TRIM(first_name) IS NULL OR LENGTH(TRIM(first_name)) = 0 THEN 'Empty first_name'
           WHEN email LIKE 'test%@test.com' THEN 'Test email pattern'
           WHEN first_name LIKE '%<%' OR first_name LIKE '%>%' THEN 'Special characters'
           WHEN first_name LIKE 'AAAA%' THEN 'Fake name pattern'
           ELSE 'Other issue'
       END AS issue_type
FROM customers
WHERE TRIM(first_name) IS NULL 
   OR LENGTH(TRIM(first_name)) = 0
   OR email LIKE 'test%@test.com'
   OR first_name LIKE '%<%' 
   OR first_name LIKE '%>%'
   OR first_name LIKE 'AAAA%'
ORDER BY issue_type, customer_id;

PROMPT
PROMPT === PRODUCTS WITH DATA QUALITY ISSUES ===
SELECT product_id, product_name, product_code, unit_price, quantity_in_stock,
       CASE 
           WHEN unit_price = 0 THEN 'Zero price'
           WHEN unit_price > 10000000 THEN 'Extreme price'
           WHEN TRIM(product_name) IS NULL OR LENGTH(TRIM(product_name)) = 0 THEN 'Empty name'
           WHEN quantity_in_stock = 0 AND status_code = 'ACTIVE' THEN 'Out of stock but active'
           ELSE 'Other issue'
       END AS issue_type
FROM products
WHERE unit_price = 0 
   OR unit_price > 10000000
   OR TRIM(product_name) IS NULL 
   OR LENGTH(TRIM(product_name)) = 0
   OR (quantity_in_stock = 0 AND status_code = 'ACTIVE' AND product_code LIKE 'BAD%')
ORDER BY issue_type, product_id;

PROMPT
PROMPT === ORDERS WITH DATA QUALITY ISSUES ===
SELECT order_id, customer_id, order_date, status_code, 
       SUBSTR(shipping_address, 1, 30) AS shipping_addr,
       CASE 
           WHEN order_date < SYSDATE - 900 AND status_code = 'PENDING' THEN 'Stale pending order'
           WHEN status_code = 'DELETED' AND order_date > SYSDATE - 7 THEN 'Recently deleted'
           WHEN order_date > SYSDATE THEN 'Future date'
           WHEN TRIM(shipping_address) IS NULL OR LENGTH(TRIM(shipping_address)) = 0 THEN 'Empty address'
           ELSE 'Other issue'
       END AS issue_type
FROM orders
WHERE (order_date < SYSDATE - 900 AND status_code = 'PENDING')
   OR (status_code = 'DELETED' AND order_date > SYSDATE - 7)
   OR order_date > SYSDATE
   OR TRIM(shipping_address) IS NULL 
   OR LENGTH(TRIM(shipping_address)) = 0
ORDER BY issue_type, order_id
FETCH FIRST 20 ROWS ONLY;

PROMPT
PROMPT === ORDER ITEMS WITH DATA QUALITY ISSUES (Sample) ===
SELECT order_item_id, order_id, product_id, quantity, unit_price, discount_percent,
       CASE 
           WHEN quantity > 10000 THEN 'Extreme quantity'
           WHEN discount_percent = 100 THEN '100% discount'
           WHEN discount_percent >= 99 THEN '99% discount'
           WHEN unit_price > 10000000 THEN 'Extreme price'
           ELSE 'Other issue'
       END AS issue_type
FROM order_items
WHERE quantity > 10000
   OR discount_percent >= 99
   OR unit_price > 10000000
ORDER BY issue_type, order_item_id
FETCH FIRST 20 ROWS ONLY;

PROMPT
PROMPT ================================================================================
PROMPT DATA QUALITY VERIFICATION COMPLETE
PROMPT ================================================================================
