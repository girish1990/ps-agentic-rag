#!/bin/bash

# Agentic RAG - Start Development Environment
# Starts database and prepares for local testing

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Color codes
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

print_header "Starting Agentic RAG Development Environment"

# Step 1: Start database
print_info "Starting PostgreSQL database container..."
if podman ps | grep -q local-rag-db; then
    print_success "Database already running"
else
    podman start local-rag-db || podman-compose up -d
    sleep 3
    print_success "Database started"
fi

# Step 2: Verify database connection
print_info "Verifying database connection..."
RETRY=0
MAX_RETRY=10
while [ $RETRY -lt $MAX_RETRY ]; do
    if python3 -c "import psycopg2; psycopg2.connect('host=localhost port=5433 database=vectors_db user=admin password=password123')" 2>/dev/null; then
        print_success "Database ready"
        break
    fi
    RETRY=$((RETRY + 1))
    if [ $RETRY -lt $MAX_RETRY ]; then
        echo "  Waiting for database... ($RETRY/$MAX_RETRY)"
        sleep 1
    fi
done

if [ $RETRY -eq $MAX_RETRY ]; then
    echo "⚠ Database connection timeout. Check logs:"
    podman logs local-rag-db
    exit 1
fi

# Step 3: Check Python packages
print_info "Checking Python packages..."
if python3 -c "import strands, openai, psycopg2, pypdf" 2>/dev/null; then
    print_success "All packages available"
else
    print_info "Installing missing packages..."
    pip install -q -r "$SCRIPT_DIR/requirements.txt"
    print_success "Packages installed"
fi

# Step 4: Display menu
echo ""
print_header "Development Environment Ready"
echo ""
echo "Available commands:"
echo "  1. Run agent:     python agent.py"
echo "  2. Ingest data:   python ingest.py"
echo "  3. Query DB:      psql -h localhost -p 5433 -U admin -d vectors_db"
echo "  4. View logs:     podman logs local-rag-db"
echo "  5. Stop db:       podman stop local-rag-db"
echo ""
echo "Database Details:"
echo "  Host: localhost:5433"
echo "  User: admin"
echo "  Password: password123"
echo "  Database: vectors_db"
echo ""
