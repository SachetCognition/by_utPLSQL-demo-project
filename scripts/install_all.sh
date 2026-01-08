#!/bin/bash
# Script to install utPLSQL framework, demo project, and persistent tables
# Run this after setting up the persistent database with setup_persistent_db.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Default utPLSQL version
UTPLSQL_VERSION=${UTPLSQL_VERSION:-v3.1.13}

echo "=========================================="
echo "Installing utPLSQL and Demo Project"
echo "=========================================="

cd "$PROJECT_DIR"

# Check if database is running
if ! docker ps --format '{{.Names}}' | grep -q "oracle-xe-persistent"; then
    echo "Error: Oracle database container is not running."
    echo "Please run ./scripts/setup_persistent_db.sh first."
    exit 1
fi

# Step 1: Install utPLSQL framework
echo ""
echo "Step 1: Installing utPLSQL ${UTPLSQL_VERSION}..."
if [ -d "utPLSQL" ]; then
    echo "Removing existing utPLSQL directory..."
    rm -rf utPLSQL
fi

git clone --depth=1 --branch=${UTPLSQL_VERSION} https://github.com/utPLSQL/utPLSQL.git utPLSQL
chmod -R go+w $(pwd)/utPLSQL/source

docker run --rm -v $(pwd)/utPLSQL:/utPLSQL -w /utPLSQL/source --network host \
    --entrypoint sqlplus gvenzl/oracle-xe:21-slim \
    sys/oracle@//127.0.0.1:1521/XE as sysdba @install_headless.sql UT3 UT3 users

echo "utPLSQL installed successfully!"

# Step 2: Create demo user and install demo project
echo ""
echo "Step 2: Creating demo user and installing demo project..."
docker run --rm -v $(pwd):/work -w /work --network host \
    --entrypoint sqlplus gvenzl/oracle-xe:21-slim \
    sys/oracle@//127.0.0.1:1521/XE as sysdba @source/create_user.sql

docker run --rm -v $(pwd):/work -w /work --network host \
    --entrypoint sqlplus gvenzl/oracle-xe:21-slim \
    ut3_demo/ut3_demo@//127.0.0.1:1521/XE @source/install.sql

echo "Demo project installed successfully!"

# Step 3: Install persistent tables
echo ""
echo "Step 3: Installing persistent tables with varying complexity..."
docker run --rm -v $(pwd):/work -w /work --network host \
    --entrypoint sqlplus gvenzl/oracle-xe:21-slim \
    ut3_demo/ut3_demo@//127.0.0.1:1521/XE @source/persistent_tables/install_persistent_tables.sql

echo "Persistent tables installed successfully!"

# Step 4: Install unit tests
echo ""
echo "Step 4: Installing unit tests..."
sh "$SCRIPT_DIR/3_install_tests.sh"

echo ""
echo "=========================================="
echo "Installation Complete!"
echo "=========================================="
echo ""
echo "You can now:"
echo "  1. Run tests: ./scripts/4_run_tests.sh"
echo "  2. Connect to database: sqlplus ut3_demo/ut3_demo@//127.0.0.1:1521/XE"
echo "  3. Verify data persistence by stopping and restarting the container"
echo ""
