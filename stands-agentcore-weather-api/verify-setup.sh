#!/bin/bash

# Weather Agent - Verify Setup
# Checks all prerequisites and dependencies

set -e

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

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

print_header "Weather Agent - Setup Verification"

CHECKS_PASSED=0
CHECKS_FAILED=0

# Check Python
print_info "Checking Python..."
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version | awk '{print $2}')
    print_success "Python $PYTHON_VERSION"
    ((CHECKS_PASSED++))
else
    print_error "Python 3 not found"
    ((CHECKS_FAILED++))
fi

# Check pip
print_info "Checking pip..."
if command -v pip3 &> /dev/null; then
    print_success "pip is installed"
    ((CHECKS_PASSED++))
else
    print_error "pip3 not found"
    ((CHECKS_FAILED++))
fi

# Check AWS CLI
print_info "Checking AWS CLI..."
if command -v aws &> /dev/null; then
    AWS_VERSION=$(aws --version | awk '{print $1}')
    print_success "AWS CLI installed"
    ((CHECKS_PASSED++))
else
    print_warn "AWS CLI not found (optional for local testing)"
    ((CHECKS_FAILED++))
fi

# Check .env file
print_info "Checking .env file..."
if [ -f ".env" ]; then
    print_success ".env file exists"
    
    if grep -q "WEATHER_API_KEY=" .env; then
        if grep "WEATHER_API_KEY=" .env | grep -q "your-"; then
            print_error "WEATHER_API_KEY not configured"
            ((CHECKS_FAILED++))
        else
            print_success "WEATHER_API_KEY configured"
            ((CHECKS_PASSED++))
        fi
    fi
else
    print_error ".env file not found"
    ((CHECKS_FAILED++))
fi

# Check requirements
print_info "Checking requirements.txt..."
if [ -f "requirements.txt" ]; then
    print_success "requirements.txt found"
    ((CHECKS_PASSED++))
else
    print_error "requirements.txt not found"
    ((CHECKS_FAILED++))
fi

# Summary
echo ""
print_header "Verification Summary"
echo -e "${GREEN}Passed: $CHECKS_PASSED${NC}"
echo -e "${RED}Failed: $CHECKS_FAILED${NC}"

if [ $CHECKS_FAILED -eq 0 ]; then
    echo ""
    print_success "All checks passed! Ready to start."
    echo ""
    print_info "Next steps:"
    echo "  1. Run: bash start-dev.sh      (for interactive agent)"
    echo "  2. Or:  bash start-api.sh      (for API server)"
else
    echo ""
    print_error "Some checks failed. Please fix the issues above."
    exit 1
fi
