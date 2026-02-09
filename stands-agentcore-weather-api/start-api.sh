#!/bin/bash

# Weather Agent - API Server Startup
# Starts the FastAPI server for REST API access

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Color codes
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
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

print_header "Starting Weather Agent API Server"

# Check for .env file
if [ ! -f "$SCRIPT_DIR/.env" ]; then
    echo "❌ .env file not found!"
    exit 1
fi

# Create virtual environment if needed
if [ ! -d "$SCRIPT_DIR/.venv" ]; then
    print_info "Creating virtual environment..."
    python3 -m venv "$SCRIPT_DIR/.venv"
fi

# Activate and install
source "$SCRIPT_DIR/.venv/bin/activate"
pip install -q -r "$SCRIPT_DIR/requirements.txt"
pip install -q fastapi uvicorn

print_header "🚀 API Server Starting"
print_info "Endpoint: http://localhost:8000"
print_info "Docs: http://localhost:8000/docs"
print_info ""

python3 "$SCRIPT_DIR/api_server.py"
