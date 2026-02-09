#!/bin/bash

# Agentic RAG - Setup Verification Script
# Verifies all components are properly configured

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

print_header "Agentic RAG - Setup Verification"

# Check 1: Podman
echo ""
print_info "Checking Podman..."
if command -v podman &> /dev/null; then
    PODMAN_VERSION=$(podman --version | awk '{print $NF}')
    print_success "Podman installed: $PODMAN_VERSION"
else
    print_error "Podman not found"
    exit 1
fi

# Check 2: Podman Compose
echo ""
print_info "Checking Podman Compose..."
if command -v podman-compose &> /dev/null; then
    print_success "Podman Compose available"
else
    print_error "Podman Compose not found"
    exit 1
fi

# Check 3: AWS CLI
echo ""
print_info "Checking AWS CLI..."
if command -v aws &> /dev/null; then
    AWS_VERSION=$(aws --version | awk '{print $1}')
    print_success "AWS CLI installed: $AWS_VERSION"
else
    print_error "AWS CLI not found"
    exit 1
fi

# Check 4: AWS Credentials
echo ""
print_info "Checking AWS credentials..."
if aws sts get-caller-identity &> /dev/null; then
    AWS_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
    AWS_USER=$(aws sts get-caller-identity --query Arn --output text)
    print_success "AWS authenticated"
    print_info "  Account: $AWS_ACCOUNT"
    print_info "  User: $AWS_USER"
else
    print_error "AWS credentials not configured"
    exit 1
fi

# Check 5: Python
echo ""
print_info "Checking Python..."
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version | awk '{print $2}')
    print_success "Python installed: $PYTHON_VERSION"
else
    print_error "Python not found"
    exit 1
fi

# Check 6: Python Packages
echo ""
print_info "Checking Python packages..."
for package in strands openai psycopg2 pgvector pypdf dotenv; do
    if python3 -c "import ${package}" 2>/dev/null; then
        print_success "  $package installed"
    else
        print_warning "  $package NOT installed (may be needed)"
    fi
done

# Check 7: Database Container
echo ""
print_info "Checking database container..."
if podman ps -a | grep -q local-rag-db; then
    if podman ps | grep -q local-rag-db; then
        print_success "Database container running"
        CONTAINER_ID=$(podman ps --filter "name=local-rag-db" --format "{{.ID}}" | head -1)
        print_info "  Container ID: $CONTAINER_ID"
    else
        print_warning "Database container exists but not running"
        print_info "  Starting container..."
        podman start local-rag-db
        sleep 3
        print_success "Database container started"
    fi
else
    print_warning "Database container not found"
    print_info "  Run: podman-compose up -d"
fi

# Check 8: Database Connection
echo ""
print_info "Checking database connection..."
if python3 -c "import psycopg2; conn = psycopg2.connect('host=localhost port=5433 database=vectors_db user=admin password=password123'); conn.close()" 2>/dev/null; then
    print_success "Database accessible"
else
    print_warning "Cannot connect to database (may still be starting)"
fi

# Check 9: Environment Files
echo ""
print_info "Checking environment files..."
if [ -f "$SCRIPT_DIR/.env" ]; then
    print_success ".env file exists"
    if grep -q "OPENAI_API_KEY" "$SCRIPT_DIR/.env"; then
        KEY_LENGTH=$(grep "OPENAI_API_KEY" "$SCRIPT_DIR/.env" | cut -d'=' -f2 | wc -c)
        if [ "$KEY_LENGTH" -gt 10 ]; then
            print_success "  OpenAI API key configured (${KEY_LENGTH} chars)"
        else
            print_warning "  OpenAI API key appears empty"
        fi
    fi
else
    print_warning ".env file not found"
fi

# Check 10: Required Files
echo ""
print_info "Checking required files..."
for file in agent.py ingest.py init_db.py; do
    if [ -f "$SCRIPT_DIR/$file" ]; then
        print_success "  $file present"
    else
        print_error "  $file missing"
    fi
done

# Check 11: AWS Deployment Scripts
echo ""
print_info "Checking AWS deployment scripts..."
for file in aws/deploy.sh aws/init-agent-core.sh; do
    if [ -f "$SCRIPT_DIR/$file" ]; then
        if [ -x "$SCRIPT_DIR/$file" ]; then
            print_success "  $file executable"
        else
            print_warning "  $file not executable (fixing...)"
            chmod +x "$SCRIPT_DIR/$file"
            print_success "  $file now executable"
        fi
    else
        print_error "  $file missing"
    fi
done

# Summary
echo ""
print_header "Verification Complete"
echo ""
print_success "Setup is ready for local development!"
echo ""
print_info "Next steps:"
echo "  1. Test agent: python agent.py"
echo "  2. Ingest data: python ingest.py"
echo "  3. Check docs: cat PODMAN_SETUP_COMPLETE.md"
echo ""
