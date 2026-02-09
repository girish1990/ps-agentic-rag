#!/bin/bash

# Weather Agent - Start Development Environment
# Starts the weather agent for local testing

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

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

print_header "Starting Weather Agent"

# Step 1: Check for .env file
if [ ! -f "$SCRIPT_DIR/.env" ]; then
    print_error ".env file not found!"
    print_info "Creating .env from .env.example..."
    cp "$SCRIPT_DIR/.env.example" "$SCRIPT_DIR/.env"
    print_error "⚠️  Please update .env with your API keys:"
    echo "   - WEATHER_API_KEY (from https://openweathermap.org/api)"
    echo "   - AWS credentials (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY)"
    echo "   - BEDROCK_MODEL_ID"
    exit 1
fi

# Step 2: Check Python version
print_info "Checking Python version..."
if ! command -v python3 &> /dev/null; then
    print_error "Python 3 not found!"
    exit 1
fi
PYTHON_VERSION=$(python3 --version | awk '{print $2}')
print_success "Python $PYTHON_VERSION found"

# Step 3: Create virtual environment if needed
if [ ! -d "$SCRIPT_DIR/.venv" ]; then
    print_info "Creating virtual environment..."
    python3 -m venv "$SCRIPT_DIR/.venv"
    print_success "Virtual environment created"
fi

# Step 4: Activate virtual environment and install dependencies
print_info "Installing dependencies..."
source "$SCRIPT_DIR/.venv/bin/activate"
pip install -q -r "$SCRIPT_DIR/requirements.txt"
print_success "Dependencies installed"

# Step 5: Verify AWS credentials
print_info "Verifying AWS configuration..."
if ! aws sts get-caller-identity &> /dev/null; then
    print_error "⚠️  AWS credentials not configured!"
    print_info "Please configure AWS credentials or update .env with AWS credentials"
else
    AWS_ACCOUNT=$(aws sts get-caller-identity --query 'Account' --output text)
    print_success "AWS account verified: $AWS_ACCOUNT"
fi

# Step 6: Test Bedrock access
print_info "Testing Bedrock access..."
if python3 -c "import boto3; boto3.client('bedrock').list_foundation_models()" 2>/dev/null; then
    print_success "Bedrock access verified"
else
    print_error "⚠️  Cannot access Bedrock. Check AWS credentials and region."
fi

# Step 7: Start the agent
print_header "🌤️  Weather Agent Ready!"
print_info "Starting interactive agent..."
echo ""

python3 "$SCRIPT_DIR/agent.py"
