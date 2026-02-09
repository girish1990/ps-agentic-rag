#!/bin/bash

# Cruise Finder - Quick Start Script
# This script sets up and starts all services for the RAG cruise recommendation system

set -e

echo "🚀 Cruise Finder - Full Stack Setup"
echo "===================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

PROJECT_ROOT="/Users/girnatas0/learning/WS/genAI/ps-agentic-rag"
CRUISE_DIR="${PROJECT_ROOT}/cruise-recommendation"
UI_DIR="${PROJECT_ROOT}/CRUISE_FINDER_UI"

# Function to print colored output
print_step() {
    echo -e "${BLUE}→${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check prerequisites
print_step "Checking prerequisites..."

# Check Python
if ! command -v python3 &> /dev/null; then
    print_error "Python 3 not found"
    exit 1
fi
print_success "Python 3 found: $(python3 --version)"

# Check Node.js
if ! command -v node &> /dev/null; then
    print_error "Node.js not found"
    exit 1
fi
print_success "Node.js found: $(node --version)"

# Check npm
if ! command -v npm &> /dev/null; then
    print_error "npm not found"
    exit 1
fi
print_success "npm found: $(npm --version)"

# Check Podman/Docker
if ! command -v podman &> /dev/null && ! command -v docker &> /dev/null; then
    print_warning "Neither podman nor docker found"
    print_warning "Make sure OpenSearch and PostgreSQL are running manually"
else
    CONTAINER_CMD=$(command -v podman || command -v docker)
    print_success "Container runtime found: $CONTAINER_CMD"
fi

echo ""
print_step "Setting up backend services..."

# Check if OpenSearch is running
if curl -s -u admin:admin http://localhost:9200/_cluster/health > /dev/null 2>&1; then
    print_success "OpenSearch is running ✓"
else
    print_warning "OpenSearch is not running"
    print_warning "If using containers, start with: docker-compose up -d"
fi

# Check if PostgreSQL is running
if psql -h localhost -U postgres -c "SELECT 1" > /dev/null 2>&1; then
    print_success "PostgreSQL is running ✓"
else
    print_warning "PostgreSQL is not running"
    print_warning "If using containers, start with: docker-compose up -d"
fi

echo ""
print_step "Installing Python dependencies..."
cd "$CRUISE_DIR"

# Create virtual environment if it doesn't exist
if [ ! -d ".venv" ]; then
    python3 -m venv .venv
    print_success "Created Python virtual environment"
fi

# Activate virtual environment
source .venv/bin/activate

# Install/upgrade pip
pip install --upgrade pip -q

# Install required packages
pip install -q fastapi uvicorn opensearch-py openai

print_success "Python dependencies installed"

echo ""
print_step "Checking if cruise data is indexed..."

# Try to ingest data
if python3 ingest_cruise_data.py > /dev/null 2>&1; then
    print_success "Cruise data verified"
else
    print_warning "Could not verify cruise data - it may need to be re-indexed"
fi

echo ""
print_step "Setting up frontend..."
cd "$UI_DIR"

if [ ! -d "node_modules" ]; then
    npm install -q
    print_success "Frontend dependencies installed"
else
    print_success "Frontend dependencies already installed"
fi

echo ""
echo "===================================="
echo -e "${GREEN}✓ Setup Complete!${NC}"
echo "===================================="
echo ""
echo "📋 Next steps:"
echo ""
echo "1. Start the Python backend (in Terminal 1):"
echo "   ${BLUE}cd $CRUISE_DIR${NC}"
echo "   ${BLUE}source .venv/bin/activate${NC}"
echo "   ${BLUE}python api_server.py${NC}"
echo ""
echo "2. Start the Next.js frontend (in Terminal 2):"
echo "   ${BLUE}cd $UI_DIR${NC}"
echo "   ${BLUE}npm run dev${NC}"
echo ""
echo "3. Open in browser:"
echo "   ${BLUE}http://localhost:3000${NC}"
echo ""
echo "📚 Documentation:"
echo "   - Full setup guide: ${BLUE}SETUP_GUIDE.md${NC}"
echo "   - Frontend README:  ${BLUE}CRUISE_FINDER_UI/README.md${NC}"
echo "   - Backend README:   ${BLUE}cruise-recommendation/README.md${NC}"
echo ""
echo "🧪 Test queries to try:"
echo "   - 'spring cruises with kids friendly excursions'"
echo "   - Budget: \$500-\$2000"
echo "   - Season: summer"
echo ""
echo "💡 Tips:"
echo "   - Keep both servers running in separate terminals"
echo "   - Frontend at http://localhost:3000"
echo "   - Backend API at http://localhost:5000"
echo "   - API docs at http://localhost:5000/docs"
echo ""
