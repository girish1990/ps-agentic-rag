#!/bin/bash

# Agentic RAG - Build Container Image with Podman
# Builds and optionally pushes image to ECR

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
AWS_DIR="$SCRIPT_DIR/aws"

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

print_header "Agentic RAG - Build with Podman"

# Check Podman
if ! command -v podman &> /dev/null; then
    print_error "Podman not found"
    exit 1
fi
print_success "Podman available"

# Get AWS info
if ! aws sts get-caller-identity &> /dev/null; then
    print_error "AWS credentials not configured"
    exit 1
fi

AWS_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=${AWS_REGION:-us-east-1}
ECR_REPO="agentic-rag-agent"
ECR_URI="$AWS_ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO"

print_success "AWS Account: $AWS_ACCOUNT"
print_success "AWS Region: $AWS_REGION"

# Step 1: Build local image
print_header "Building Local Image"

IMAGE_TAG="agentic-rag-agent:latest"
print_info "Building image: $IMAGE_TAG"

if podman build -t "$IMAGE_TAG" -f "$AWS_DIR/Dockerfile" "$SCRIPT_DIR"; then
    print_success "Local image built successfully"
else
    print_error "Build failed"
    exit 1
fi

# Get image size
IMAGE_SIZE=$(podman images "$IMAGE_TAG" --format "{{.Size}}")
print_info "Image size: $IMAGE_SIZE"

# Step 2: Optional push to ECR
echo ""
read -p "Push to ECR? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_header "Pushing to ECR"
    
    # Check if ECR repo exists
    if ! aws ecr describe-repositories --repository-names "$ECR_REPO" --region "$AWS_REGION" 2>/dev/null; then
        print_info "Creating ECR repository..."
        aws ecr create-repository \
            --repository-name "$ECR_REPO" \
            --region "$AWS_REGION" \
            --image-tag-mutability MUTABLE \
            --image-scanning-configuration scanOnPush=true
        print_success "ECR repository created"
    else
        print_info "ECR repository already exists"
    fi
    
    # Login to ECR
    print_info "Logging in to ECR..."
    aws ecr get-login-password --region "$AWS_REGION" | podman login --username AWS --password-stdin "$AWS_ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com"
    print_success "Logged in to ECR"
    
    # Tag for ECR
    TIMESTAMP=$(date +%Y%m%d-%H%M%S)
    print_info "Tagging image for ECR..."
    podman tag "$IMAGE_TAG" "$ECR_URI:latest"
    podman tag "$IMAGE_TAG" "$ECR_URI:$TIMESTAMP"
    print_success "Image tagged"
    
    # Push to ECR
    print_info "Pushing image to ECR..."
    podman push "$ECR_URI:latest"
    podman push "$ECR_URI:$TIMESTAMP"
    print_success "Image pushed to ECR"
    
    print_info "ECR Image URI: $ECR_URI:latest"
fi

# Step 3: Test image locally
echo ""
read -p "Test image locally? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_header "Testing Local Image"
    
    # Run container
    CONTAINER_NAME="agentic-rag-test-$(date +%s)"
    print_info "Starting test container: $CONTAINER_NAME"
    
    podman run -d \
        --name "$CONTAINER_NAME" \
        -e OPENAI_API_KEY="$(grep OPENAI_API_KEY $SCRIPT_DIR/.env | cut -d '=' -f2 | tr -d '"')" \
        -e DB_HOST="host.containers.internal" \
        -e DB_PORT="5433" \
        -e DB_USER="admin" \
        -e DB_PASSWORD="password123" \
        -e DB_NAME="vectors_db" \
        "$IMAGE_TAG"
    
    sleep 2
    
    # Check logs
    print_info "Container logs:"
    podman logs "$CONTAINER_NAME"
    
    # Cleanup
    podman stop "$CONTAINER_NAME"
    podman rm "$CONTAINER_NAME"
    print_success "Test container cleaned up"
fi

# Summary
echo ""
print_header "Build Summary"
print_success "Image: $IMAGE_TAG"
print_success "Size: $IMAGE_SIZE"
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_success "ECR URI: $ECR_URI:latest"
fi
print_info "Next: Deploy to AWS with ./aws/deploy.sh"
