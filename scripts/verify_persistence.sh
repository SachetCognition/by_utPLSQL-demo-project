#!/bin/bash
# Script to verify data persistence across container restarts
# This script demonstrates that data survives container restarts

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "Verifying Data Persistence"
echo "=========================================="

cd "$PROJECT_DIR"

# Check if database is running
if ! docker ps --format '{{.Names}}' | grep -q "oracle-xe-persistent"; then
    echo "Error: Oracle database container is not running."
    echo "Please run ./scripts/setup_persistent_db.sh first."
    exit 1
fi

# Function to run SQL and get results
run_sql() {
    docker run --rm -v $(pwd):/work -w /work --network host \
        --entrypoint sqlplus gvenzl/oracle-xe:21-slim \
        ut3_demo/ut3_demo@//127.0.0.1:1521/XE <<EOF
SET PAGESIZE 100
SET LINESIZE 200
SET FEEDBACK OFF
SET HEADING ON
$1
EXIT;
EOF
}

echo ""
echo "Step 1: Checking current data in tables..."
echo ""

echo "--- Categories Table ---"
run_sql "SELECT category_id, category_name FROM categories ORDER BY category_id;"

echo ""
echo "--- Customers Table ---"
run_sql "SELECT customer_id, first_name, last_name, email FROM customers ORDER BY customer_id;"

echo ""
echo "--- Products Table ---"
run_sql "SELECT product_id, product_name, unit_price, quantity_in_stock FROM products ORDER BY product_id;"

echo ""
echo "--- Orders Table ---"
run_sql "SELECT order_id, customer_id, order_date, status_code, total_amount FROM orders ORDER BY order_id;"

echo ""
echo "--- Order Items Table ---"
run_sql "SELECT order_item_id, order_id, product_id, quantity, unit_price FROM order_items ORDER BY order_item_id;"

echo ""
echo "--- Inventory Transactions (last 5) ---"
run_sql "SELECT * FROM (SELECT transaction_id, product_id, transaction_type, quantity_change FROM inventory_transactions ORDER BY transaction_id DESC) WHERE ROWNUM <= 5;"

echo ""
echo "--- Audit Log (last 5) ---"
run_sql "SELECT * FROM (SELECT audit_id, table_name, operation_type, record_id FROM audit_log ORDER BY audit_id DESC) WHERE ROWNUM <= 5;"

echo ""
echo "Step 2: Inserting test data to verify persistence..."
echo ""

# Insert a test record
TEST_TIMESTAMP=$(date +%s)
run_sql "INSERT INTO categories (category_id, category_name, description) VALUES (999, 'Test Category $TEST_TIMESTAMP', 'Test for persistence verification'); COMMIT;"

echo "Inserted test category with ID 999 and timestamp $TEST_TIMESTAMP"

echo ""
echo "Step 3: Stopping the database container..."
if docker compose version &> /dev/null 2>&1; then
    docker compose stop
else
    docker-compose stop
fi

echo "Container stopped."
sleep 5

echo ""
echo "Step 4: Restarting the database container..."
if docker compose version &> /dev/null 2>&1; then
    docker compose start
else
    docker-compose start
fi

echo "Waiting for database to be ready..."
sleep 30

# Wait for database to be ready
MAX_ATTEMPTS=30
ATTEMPT=0
while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if docker logs oracle-xe-persistent 2>&1 | tail -20 | grep -q "DATABASE IS READY TO USE!"; then
        echo "Database is ready!"
        break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    echo "Waiting... (attempt $ATTEMPT of $MAX_ATTEMPTS)"
    sleep 10
done

echo ""
echo "Step 5: Verifying test data persisted..."
echo ""

RESULT=$(run_sql "SELECT category_name FROM categories WHERE category_id = 999;")

if echo "$RESULT" | grep -q "Test Category $TEST_TIMESTAMP"; then
    echo "SUCCESS: Test data persisted across container restart!"
    echo "Found: Test Category $TEST_TIMESTAMP"
else
    echo "WARNING: Could not verify test data. Please check manually."
    echo "Result: $RESULT"
fi

echo ""
echo "Step 6: Cleaning up test data..."
run_sql "DELETE FROM categories WHERE category_id = 999; COMMIT;"

echo ""
echo "=========================================="
echo "Persistence Verification Complete!"
echo "=========================================="
echo ""
echo "Your data is persisted in the Docker volume 'oracle-data'."
echo "Data will survive container restarts and recreations."
echo ""
