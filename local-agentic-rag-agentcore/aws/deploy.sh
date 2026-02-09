#!/bin/bash
set -e

# Agentic RAG - AWS Deployment Script
# This script helps deploy the application to AWS

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
STACK_NAME="agentic-rag-stack"
ENVIRONMENT="${ENVIRONMENT:-dev}"
REGION="${AWS_REGION:-us-east-1}"
ECR_REPO_NAME="agentic-rag-agent"

# Functions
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

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"
    
    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI not found. Please install it first."
        exit 1
    fi
    print_success "AWS CLI found"
    
    # Check Podman
    if ! command -v podman &> /dev/null; then
        print_error "Podman not found. Please install it first."
        exit 1
    fi
    print_success "Podman found"
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Run 'aws configure'"
        exit 1
    fi
    print_success "AWS credentials configured"
    
    # Get AWS Account ID
    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    print_success "AWS Account ID: $AWS_ACCOUNT_ID"
}

# Create or update CloudFormation stack
deploy_infrastructure() {
    print_header "Deploying Infrastructure (RDS)"
    
    print_info "Creating CloudFormation stack: $STACK_NAME-$ENVIRONMENT"
    
    # Check if stack exists
    if aws cloudformation describe-stacks --stack-name "$STACK_NAME-$ENVIRONMENT" --region "$REGION" 2>/dev/null; then
        print_info "Stack exists, updating..."
        CHANGE_SET_NAME="changeset-$(date +%s)"
        
        aws cloudformation create-change-set \
            --stack-name "$STACK_NAME-$ENVIRONMENT" \
            --change-set-name "$CHANGE_SET_NAME" \
            --template-body "file://$SCRIPT_DIR/cloudformation-rds.yaml" \
            --parameters \
                ParameterKey=EnvironmentName,ParameterValue=$ENVIRONMENT \
                ParameterKey=DBName,ParameterValue=vectors_db \
                ParameterKey=DBUser,ParameterValue=admin \
                ParameterKey=DBPassword,ParameterValue="$(grep DB_PASSWORD $PROJECT_DIR/.env | cut -d '=' -f2 || echo 'Change@Me123')" \
            --region "$REGION" \
            --capabilities CAPABILITY_IAM
        
        aws cloudformation execute-change-set \
            --change-set-name "$CHANGE_SET_NAME" \
            --stack-name "$STACK_NAME-$ENVIRONMENT" \
            --region "$REGION"
        
        print_info "Waiting for stack update to complete..."
        aws cloudformation wait stack-update-complete \
            --stack-name "$STACK_NAME-$ENVIRONMENT" \
            --region "$REGION"
    else
        print_info "Creating new stack..."
        
        aws cloudformation create-stack \
            --stack-name "$STACK_NAME-$ENVIRONMENT" \
            --template-body "file://$SCRIPT_DIR/cloudformation-rds.yaml" \
            --parameters \
                ParameterKey=EnvironmentName,ParameterValue=$ENVIRONMENT \
                ParameterKey=DBName,ParameterValue=vectors_db \
                ParameterKey=DBUser,ParameterValue=admin \
                ParameterKey=DBPassword,ParameterValue="$(grep DB_PASSWORD $PROJECT_DIR/.env | cut -d '=' -f2 || echo 'Change@Me123')" \
            --region "$REGION" \
            --capabilities CAPABILITY_IAM \
            --tags \
                Key=Project,Value=agentic-rag \
                Key=Environment,Value=$ENVIRONMENT
        
        print_info "Waiting for stack creation to complete..."
        aws cloudformation wait stack-create-complete \
            --stack-name "$STACK_NAME-$ENVIRONMENT" \
            --region "$REGION"
    fi
    
    print_success "Infrastructure deployment complete"
    
    # Get stack outputs
    print_info "Getting stack outputs..."
    aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME-$ENVIRONMENT" \
        --region "$REGION" \
        --query 'Stacks[0].Outputs' \
        --output table
}

# Create ECR repository
create_ecr_repository() {
    print_header "Setting up ECR Repository"
    
    print_info "Creating ECR repository: $ECR_REPO_NAME"
    
    if aws ecr describe-repositories --repository-names "$ECR_REPO_NAME" --region "$REGION" 2>/dev/null; then
        print_warning "Repository already exists"
    else
        aws ecr create-repository \
            --repository-name "$ECR_REPO_NAME" \
            --region "$REGION" \
            --image-tag-mutability MUTABLE \
            --image-scanning-configuration scanOnPush=true \
            --tags \
                Key=Project,Value=agentic-rag \
                Key=Environment,Value=$ENVIRONMENT
        
        print_success "ECR repository created"
    fi
    
    # Get ECR URI
    ECR_URI="$AWS_ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/$ECR_REPO_NAME"
    print_info "ECR URI: $ECR_URI"
}

# Build and push container image using Podman
build_and_push_image() {
    print_header "Building and Pushing Container Image (Podman)"
    
    # Login to ECR
    print_info "Logging in to ECR..."
    aws ecr get-login-password --region "$REGION" | podman login --username AWS --password-stdin "$AWS_ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"
    print_success "Logged in to ECR"
    
    # Build image
    print_info "Building container image with Podman..."
    podman build -t "$ECR_REPO_NAME:latest" -f "$SCRIPT_DIR/Dockerfile" "$PROJECT_DIR"
    print_success "Container image built"
    
    # Tag image for ECR
    podman tag "$ECR_REPO_NAME:latest" "$ECR_URI:latest"
    podman tag "$ECR_REPO_NAME:latest" "$ECR_URI:$(date +%Y%m%d-%H%M%S)"
    
    # Push image
    print_info "Pushing image to ECR..."
    podman push "$ECR_URI:latest"
    print_success "Image pushed to ECR"
}

# Update Secrets Manager
update_secrets() {
    print_header "Updating AWS Secrets Manager"
    
    # Get RDS endpoint from CloudFormation
    RDS_ENDPOINT=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME-$ENVIRONMENT" \
        --region "$REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`RDSEndpoint`].OutputValue' \
        --output text)
    
    print_info "RDS Endpoint: $RDS_ENDPOINT"
    
    # Store OpenAI API Key
    print_info "Storing OpenAI API Key in Secrets Manager..."
    OPENAI_API_KEY=$(grep OPENAI_API_KEY "$PROJECT_DIR/.env" | cut -d '=' -f2 | tr -d '"')
    
    if aws secretsmanager describe-secret --secret-id "agentic-rag/openai-api-key" --region "$REGION" 2>/dev/null; then
        aws secretsmanager update-secret \
            --secret-id "agentic-rag/openai-api-key" \
            --secret-string "$OPENAI_API_KEY" \
            --region "$REGION"
        print_success "OpenAI API Key updated"
    else
        aws secretsmanager create-secret \
            --name "agentic-rag/openai-api-key" \
            --description "OpenAI API Key for Agentic RAG" \
            --secret-string "$OPENAI_API_KEY" \
            --region "$REGION" \
            --tags \
                Key=Project,Value=agentic-rag \
                Key=Environment,Value=$ENVIRONMENT
        print_success "OpenAI API Key stored"
    fi
    
    print_success "Secrets updated"
}

# Initialize database
init_database() {
    print_header "Initializing Database"
    
    print_info "Getting RDS credentials..."
    RDS_ENDPOINT=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME-$ENVIRONMENT" \
        --region "$REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`RDSEndpoint`].OutputValue' \
        --output text)
    
    print_info "RDS Endpoint: $RDS_ENDPOINT"
    print_warning "Please run the following command to initialize the database:"
    echo ""
    echo -e "${YELLOW}cd $PROJECT_DIR${NC}"
    echo -e "${YELLOW}python init_db.py --host=$RDS_ENDPOINT --user=admin --password=YOUR_PASSWORD${NC}"
    echo ""
}

# Main menu
show_menu() {
    print_header "Agentic RAG - AWS Deployment"
    echo ""
    echo "Select deployment step:"
    echo "1) Check prerequisites"
    echo "2) Deploy infrastructure (RDS)"
    echo "3) Setup ECR repository"
    echo "4) Build and push Docker image"
    echo "5) Update Secrets Manager"
    echo "6) Initialize database"
    echo "7) Full deployment (all steps)"
    echo "8) Exit"
    echo ""
}

# Full deployment
full_deployment() {
    check_prerequisites
    deploy_infrastructure
    create_ecr_repository
    build_and_push_image
    update_secrets
    init_database
    
    print_header "Deployment Summary"
    print_success "AWS infrastructure deployed successfully!"
    print_info "Next steps:"
    echo "1. Initialize the RDS database using init_db.py"
    echo "2. Deploy to ECS Fargate using the AWS Console or AWS CLI"
    echo "3. Test the deployment and verify logs"
}

# Main script
case "${1:-menu}" in
    check)
        check_prerequisites
        ;;
    infra)
        check_prerequisites
        deploy_infrastructure
        ;;
    ecr)
        check_prerequisites
        create_ecr_repository
        ;;
    image)
        check_prerequisites
        build_and_push_image
        ;;
    secrets)
        check_prerequisites
        update_secrets
        ;;
    init-db)
        check_prerequisites
        init_database
        ;;
    full)
        full_deployment
        ;;
    menu|*)
        while true; do
            show_menu
            read -p "Enter your choice (1-8): " choice
            case $choice in
                1) check_prerequisites ;;
                2) check_prerequisites && deploy_infrastructure ;;
                3) check_prerequisites && create_ecr_repository ;;
                4) check_prerequisites && build_and_push_image ;;
                5) check_prerequisites && update_secrets ;;
                6) check_prerequisites && init_database ;;
                7) full_deployment ;;
                8) print_success "Exiting..."; exit 0 ;;
                *) print_error "Invalid option. Please try again." ;;
            esac
            echo ""
            read -p "Press Enter to continue..."
        done
        ;;
esac
