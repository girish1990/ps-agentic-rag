#!/bin/bash

# Weather Agent - AWS Deployment Script
# Deploys the Weather Agent to AWS using CloudFormation

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$( cd "$SCRIPT_DIR/.." && pwd )"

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

# Configuration
ENVIRONMENT=${1:-dev}
AWS_REGION=${2:-us-east-1}
REGISTRY_NAME="weather-agent"

print_header "Weather Agent - AWS Deployment"

# Step 1: Verify prerequisites
print_info "Checking prerequisites..."

if ! command -v aws &> /dev/null; then
    print_error "AWS CLI not found"
    exit 1
fi

if ! command -v docker &> /dev/null && ! command -v podman &> /dev/null; then
    print_error "Docker or Podman not found"
    exit 1
fi

print_success "Prerequisites verified"

# Step 2: Get AWS account info
print_info "Getting AWS account information..."
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
print_success "AWS Account: $ACCOUNT_ID"

# Step 3: Create ECR repository
print_info "Creating ECR repository..."
REPO_NAME="weather-agent"
REPO_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${REPO_NAME}"

if aws ecr describe-repositories --repository-names $REPO_NAME --region $AWS_REGION 2>/dev/null; then
    print_success "ECR repository already exists: $REPO_URI"
else
    aws ecr create-repository \
        --repository-name $REPO_NAME \
        --region $AWS_REGION \
        --image-scanning-configuration scanOnPush=true \
        --encryption-configuration encryptionType=AES256
    print_success "ECR repository created: $REPO_URI"
fi

# Step 4: Build and push image
print_info "Building and pushing Docker image..."
CONTAINER_CMD="docker"
if ! command -v docker &> /dev/null; then
    CONTAINER_CMD="podman"
fi

# Build image
print_info "Building image for linux/amd64..."
$CONTAINER_CMD build --platform linux/amd64 -t ${REPO_NAME}:latest -f "$SCRIPT_DIR/Dockerfile" "$PROJECT_ROOT"

# Login to ECR
print_info "Logging in to ECR..."
aws ecr get-login-password --region $AWS_REGION | \
    $CONTAINER_CMD login --username AWS --password-stdin $REPO_URI

# Tag and push
$CONTAINER_CMD tag ${REPO_NAME}:latest ${REPO_URI}:latest
print_info "Pushing image to ECR..."
$CONTAINER_CMD push ${REPO_URI}:latest
print_success "Image pushed to ECR"

# Step 5: Store secrets in Secrets Manager
print_info "Setting up AWS Secrets Manager..."
if [ -f "$PROJECT_ROOT/.env" ]; then
    WEATHER_API_KEY=$(grep "WEATHER_API_KEY=" "$PROJECT_ROOT/.env" | cut -d'=' -f2)
    
    if [ ! -z "$WEATHER_API_KEY" ] && [ "$WEATHER_API_KEY" != "your-openweathermap-api-key-here" ]; then
        aws secretsmanager create-secret \
            --name weather-agent/api-key \
            --secret-string "$WEATHER_API_KEY" \
            --region $AWS_REGION 2>/dev/null || \
        aws secretsmanager update-secret \
            --secret-id weather-agent/api-key \
            --secret-string "$WEATHER_API_KEY" \
            --region $AWS_REGION
        print_success "Weather API key stored in Secrets Manager"
    fi
fi

# Step 6: Deploy CloudFormation stack
print_info "Deploying CloudFormation stack..."
STACK_NAME="weather-agent-${ENVIRONMENT}"

aws cloudformation deploy \
    --template-file "$SCRIPT_DIR/cloudformation-template.yaml" \
    --stack-name $STACK_NAME \
    --region $AWS_REGION \
    --parameter-overrides \
        EnvironmentName=$ENVIRONMENT \
        ContainerImage=${REPO_URI}:latest \
        WeatherApiKey=placeholder \
    --capabilities CAPABILITY_NAMED_IAM \
    --no-fail-on-empty-changeset

print_success "CloudFormation stack deployed"

# Step 7: Get outputs
print_info "Retrieving stack outputs..."
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $AWS_REGION \
    --query 'Stacks[0].Outputs')

print_header "Deployment Complete!"
echo ""
print_success "Weather Agent deployed successfully"
echo ""
print_info "Stack Information:"
echo "$OUTPUTS" | jq '.'
echo ""
print_info "Next steps:"
echo "  1. Access the API at the LoadBalancer URL above"
echo "  2. Check logs: aws logs tail /ecs/weather-agent-${ENVIRONMENT} --follow --region ${AWS_REGION}"
echo "  3. View ECS service: https://console.aws.amazon.com/ecs/home?region=${AWS_REGION}"
