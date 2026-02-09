#!/bin/bash
set -e

# Agentic RAG - AWS Agent Core Setup Script
# This script initializes the application for AWS Agent Core deployment

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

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

# Check if running from correct directory
if [ ! -f "$PROJECT_DIR/agent.py" ]; then
    print_error "agent.py not found. Please run this script from the project root."
    exit 1
fi

print_header "Agentic RAG - AWS Agent Core Setup"

# Step 1: Verify AWS configuration
print_info "Step 1: Verifying AWS configuration..."

if ! aws sts get-caller-identity &> /dev/null; then
    print_error "AWS credentials not configured"
    print_warning "Run 'aws configure' to set up credentials"
    exit 1
fi

AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=$(aws configure get region 2>/dev/null || echo "us-east-1")

print_success "AWS Account: $AWS_ACCOUNT_ID"
print_success "AWS Region: $AWS_REGION"

# Step 2: Check environment file
print_info "Step 2: Checking environment configuration..."

if [ ! -f "$PROJECT_DIR/.env" ]; then
    print_warning "Missing .env file. Creating from template..."
    cp "$SCRIPT_DIR/.env.aws.template" "$PROJECT_DIR/.env.aws"
    print_warning "Please edit $PROJECT_DIR/.env.aws with your values"
    print_warning "Then copy to $PROJECT_DIR/.env"
    exit 1
fi

print_success "Environment file exists"

# Step 3: Validate Python dependencies
print_info "Step 3: Checking Python dependencies..."

if ! command -v python3 &> /dev/null; then
    print_error "Python 3 not found"
    exit 1
fi

print_success "Python 3 found"

# Step 4: Check Podman
print_info "Step 4: Checking Podman..."

if ! command -v podman &> /dev/null; then
    print_error "Podman not found. Install Podman Desktop"
    exit 1
fi

print_success "Podman found"

# Step 5: Create AWS resources structure
print_info "Step 5: Setting up AWS resources structure..."

mkdir -p "$PROJECT_DIR/aws/logs"
mkdir -p "$PROJECT_DIR/aws/config"
print_success "Created AWS directories"

# Step 6: Generate configuration files if missing
print_info "Step 6: Generating configuration files..."

# Update task definition with account ID and region
if [ -f "$SCRIPT_DIR/ecs-task-definition.json" ]; then
    cp "$SCRIPT_DIR/ecs-task-definition.json" "$PROJECT_DIR/aws/ecs-task-definition.json"
    
    # Replace placeholders (macOS compatible)
    sed -i '' "s/ACCOUNT_ID/$AWS_ACCOUNT_ID/g" "$PROJECT_DIR/aws/ecs-task-definition.json"
    sed -i '' "s/REGION/$AWS_REGION/g" "$PROJECT_DIR/aws/ecs-task-definition.json"
    
    print_success "Updated ECS task definition"
fi

# Step 7: Create deployment guide
print_info "Step 7: Creating deployment guide..."

cat > "$PROJECT_DIR/AWS_DEPLOYMENT_GUIDE.md" << 'EOF'
# Agentic RAG - AWS Deployment Guide

## Prerequisites
- AWS CLI v2 installed and configured
- Docker Desktop installed
- OpenAI API key
- AWS Account with appropriate permissions

## Deployment Steps

### 1. Configure AWS Credentials
```bash
aws configure
```

### 2. Setup Environment
```bash
cd local-agentic-rag-agentcore
cp aws/.env.aws.template .env.aws
# Edit .env.aws with your OpenAI API key
```

### 3. Run Full Deployment
```bash
chmod +x aws/deploy.sh
./aws/deploy.sh full
```

### 4. Alternative: Step-by-Step Deployment
```bash
# Check prerequisites
./aws/deploy.sh check

# Deploy infrastructure (RDS)
./aws/deploy.sh infra

# Setup ECR
./aws/deploy.sh ecr

# Build and push Docker image
./aws/deploy.sh image

# Update Secrets
./aws/deploy.sh secrets

# Initialize database
./aws/deploy.sh init-db
```

## Architecture

### AWS Services Used
- **RDS**: PostgreSQL with pgvector for vector storage
- **ECR**: Container registry for Docker images
- **ECS/Fargate**: Container orchestration
- **Secrets Manager**: Credential management
- **CloudWatch**: Logging and monitoring
- **IAM**: Access control

### Database Setup
The CloudFormation template creates:
- PostgreSQL 16 with pgvector extension
- Automated backups (7 day retention)
- Enhanced monitoring
- CloudWatch alarms for CPU and connections
- Secrets Manager integration

### Deployment Options
1. **Local Testing**: Use docker-compose-aws.yaml
2. **ECS Fargate**: Recommended for production
3. **EC2**: For more control and customization

## Configuration

### Environment Variables
See `aws/.env.aws.template` for all available options:
- `DB_HOST`: RDS endpoint
- `DB_PORT`: Database port
- `DB_NAME`: Database name
- `DB_USER`: Database user
- `OPENAI_API_KEY`: OpenAI API key
- `AWS_REGION`: AWS region

### Secrets Manager
Secrets are stored in AWS Secrets Manager:
- `agentic-rag/openai-api-key`: OpenAI API key
- `agentic-rag/db/dev`: Database credentials

## Monitoring and Logging

### CloudWatch Logs
Logs are sent to `/ecs/agentic-rag-agent`

View logs:
```bash
aws logs tail /ecs/agentic-rag-agent --follow
```

### CloudWatch Alarms
- CPU utilization > 80%
- Database connections > 80

## Troubleshooting

### Connection Issues
```bash
# Test RDS connection
psql -h <RDS_ENDPOINT> -U admin -d vectors_db
```

### Docker Build Issues
```bash
# Rebuild without cache
docker build --no-cache -f aws/Dockerfile -t agentic-rag-agent .
```

### Secrets Issues
```bash
# Verify secret exists
aws secretsmanager describe-secret --secret-id agentic-rag/openai-api-key

# Get secret value
aws secretsmanager get-secret-value --secret-id agentic-rag/openai-api-key
```

## Cleanup

To delete AWS resources:
```bash
# Delete CloudFormation stack
aws cloudformation delete-stack --stack-name agentic-rag-stack-dev

# Delete ECR repository
aws ecr delete-repository --repository-name agentic-rag-agent --force

# Delete secrets
aws secretsmanager delete-secret --secret-id agentic-rag/openai-api-key --force-delete-without-recovery
```

## Cost Optimization

### RDS
- Use `db.t3.micro` for dev/test (eligible for free tier)
- Use `db.t3.small` for production
- Enable auto-stop for non-production databases

### ECS
- Use Fargate Spot for non-critical workloads
- Set appropriate resource reservations
- Use CloudWatch alarms for scaling

## Next Steps

1. Test local deployment with docker-compose-aws.yaml
2. Deploy to ECS Fargate
3. Configure auto-scaling
4. Set up CI/CD pipeline with GitHub Actions or CodePipeline
5. Monitor with CloudWatch dashboards

## Support

For issues, check:
- CloudFormation events
- CloudWatch logs
- ECS task stopped reasons
- RDS performance insights
EOF

print_success "Created AWS_DEPLOYMENT_GUIDE.md"

# Step 8: Make scripts executable
print_info "Step 8: Making scripts executable..."
chmod +x "$SCRIPT_DIR/deploy.sh"
chmod +x "$SCRIPT_DIR/init-agent-core.sh"
print_success "Scripts are executable"

# Summary
print_header "Setup Complete"
print_success "AWS Agent Core setup completed successfully!"
print_info ""
print_info "Next steps:"
echo "1. Edit your environment file with AWS credentials:"
echo "   cd $PROJECT_DIR"
echo "   nano .env  (or use your editor)"
echo ""
echo "2. Review the deployment guide:"
echo "   cat AWS_DEPLOYMENT_GUIDE.md"
echo ""
echo "3. Run the deployment script:"
echo "   ./aws/deploy.sh full"
echo ""
print_info ""
print_warning "Important: Save your RDS password in a secure location!"
print_warning "The password will be stored in AWS Secrets Manager during deployment."
