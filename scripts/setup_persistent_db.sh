#!/bin/bash
# Script to set up persistent Oracle database with utPLSQL and demo tables
# This script creates a persistent Oracle database using Docker Compose

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "Setting up Persistent Oracle Database"
echo "=========================================="

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "Error: Docker is not running. Please start Docker and try again."
    exit 1
fi

# Check if docker-compose is available
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null 2>&1; then
    echo "Error: docker-compose is not installed. Please install it and try again."
    exit 1
fi

cd "$PROJECT_DIR"

# Stop and remove existing container if it exists
echo "Checking for existing containers..."
if docker ps -a --format '{{.Names}}' | grep -q "oracle-xe-persistent"; then
    echo "Stopping and removing existing oracle-xe-persistent container..."
    docker stop oracle-xe-persistent 2>/dev/null || true
    docker rm oracle-xe-persistent 2>/dev/null || true
fi

# Start the database using docker-compose
echo "Starting Oracle database with persistent storage..."
if docker compose version &> /dev/null 2>&1; then
    docker compose up -d
else
    docker-compose up -d
fi

# Wait for database to be ready
echo "Waiting for database to be ready (this may take a few minutes)..."
MAX_ATTEMPTS=60
ATTEMPT=0
while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if docker logs oracle-xe-persistent 2>&1 | grep -q "DATABASE IS READY TO USE!"; then
        echo "Database is ready!"
        break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    echo "Waiting... (attempt $ATTEMPT of $MAX_ATTEMPTS)"
    sleep 10
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
    echo "Error: Database did not start within expected time."
    echo "Check logs with: docker logs oracle-xe-persistent"
    exit 1
fi

echo ""
echo "=========================================="
echo "Database Setup Complete!"
echo "=========================================="
echo ""
echo "Connection Details:"
echo "  Host: localhost"
echo "  Port: 1521"
echo "  Service: XE"
echo "  SYS Password: oracle"
echo ""
echo "To install utPLSQL and demo project, run:"
echo "  ./scripts/install_all.sh"
echo ""
echo "To stop the database:"
echo "  docker compose down"
echo ""
echo "To stop and preserve data:"
echo "  docker compose stop"
echo ""
echo "To restart the database:"
echo "  docker compose start"
echo ""
