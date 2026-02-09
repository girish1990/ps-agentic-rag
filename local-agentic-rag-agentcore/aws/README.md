# Agentic RAG - AWS Deployment

This directory contains everything needed to deploy the Agentic RAG application to AWS.

## Quick Start

### Prerequisites
- AWS CLI v2 installed: https://aws.amazon.com/cli/
- Docker Desktop installed: https://www.docker.com/products/docker-desktop
- AWS Account with appropriate IAM permissions
- OpenAI API Key: https://platform.openai.com/account/api-keys

### 1. Configure AWS Credentials
```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Default region: us-east-1
# Default output format: json
```

Verify configuration:
```bash
aws sts get-caller-identity
```

### 2. Initial Setup
```bash
chmod +x aws/init-agent-core.sh
./aws/init-agent-core.sh
```

### 3. Configure Environment
```bash
# Edit the environment file with your OpenAI API key and AWS settings
nano .env

# Key variables to set:
# - OPENAI_API_KEY=sk-...
# - AWS_REGION=us-east-1
```

### 4. Deploy Infrastructure
```bash
chmod +x aws/deploy.sh

# Option A: Interactive menu
./aws/deploy.sh

# Option B: Full automated deployment
./aws/deploy.sh full

# Option C: Step by step
./aws/deploy.sh check      # Check prerequisites
./aws/deploy.sh infra      # Deploy RDS database
./aws/deploy.sh ecr        # Setup ECR repository
./aws/deploy.sh image      # Build and push Docker image
./aws/deploy.sh secrets    # Store credentials in Secrets Manager
./aws/deploy.sh init-db    # Initialize database
```

## Architecture

```
┌─────────────────────────────────────────────────┐
│                  AWS Account                    │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌──────────────┐        ┌──────────────┐      │
│  │   ECS/      │        │   CloudWatch │      │
│  │  Fargate    ├────────┤    Logs      │      │
│  │             │        └──────────────┘      │
│  └──────┬───────┘                              │
│         │                                      │
│         │ Connects to          ┌────────────┐ │
│         │                      │  Secrets   │ │
│         │                      │  Manager   │ │
│         │                      └────────────┘ │
│         │                                      │
│  ┌──────▼────────────┐                        │
│  │      RDS          │                        │
│  │   PostgreSQL      │                        │
│  │   + pgvector      │                        │
│  │                   │                        │
│  │ - Vector DB       │                        │
│  │ - Auto-backups    │                        │
│  │ - Monitoring      │                        │
│  └───────────────────┘                        │
│                                                 │
│  ┌──────────────┐                              │
│  │     ECR      │                              │
│  │  Container   │                              │
│  │  Registry    │                              │
│  └──────────────┘                              │
│                                                 │
└─────────────────────────────────────────────────┘
```

## File Structure

```
aws/
├── README.md                          # This file
├── cloudformation-rds.yaml            # Infrastructure as Code for RDS
├── Dockerfile                         # Container image definition
├── docker-compose-aws.yaml            # Local testing with AWS RDS
├── ecs-task-definition.json           # ECS Fargate task configuration
├── .env.aws.template                  # Environment variables template
├── deploy.sh                          # Main deployment script
├── init-agent-core.sh                 # Setup script
├── logs/                              # CloudWatch logs directory
└── config/                            # Configuration files
```

## Deployment Options

### Option 1: Docker Compose (Local Testing)
For testing with AWS RDS locally:
```bash
export DB_HOST=your-rds-endpoint.rds.amazonaws.com
export OPENAI_API_KEY=sk-...

docker-compose -f aws/docker-compose-aws.yaml up
```

### Option 2: ECS Fargate (Recommended for Production)
1. Deploy infrastructure with CloudFormation
2. Build and push Docker image to ECR
3. Create ECS cluster and service
4. Deploy task definition

### Option 3: Manual Deployment
If you prefer to deploy manually:

```bash
# 1. Create RDS database manually in AWS Console
# 2. Create ECR repository
aws ecr create-repository --repository-name agentic-rag-agent

# 3. Build and push image
docker build -f aws/Dockerfile -t agentic-rag-agent .
aws ecr get-login-password | docker login --username AWS --password-stdin <ACCOUNT>.dkr.ecr.<REGION>.amazonaws.com
docker tag agentic-rag-agent <ACCOUNT>.dkr.ecr.<REGION>.amazonaws.com/agentic-rag-agent:latest
docker push <ACCOUNT>.dkr.ecr.<REGION>.amazonaws.com/agentic-rag-agent:latest

# 4. Create ECS cluster and service manually
```

## Configuration

### Environment Variables

**Database:**
- `DB_HOST`: RDS endpoint (e.g., agentic-rag-db-dev.c9akciq32.us-east-1.rds.amazonaws.com)
- `DB_PORT`: 5432
- `DB_NAME`: vectors_db
- `DB_USER`: admin
- `DB_PASSWORD`: Managed via AWS Secrets Manager

**OpenAI:**
- `OPENAI_API_KEY`: Your OpenAI API key

**AWS:**
- `AWS_REGION`: Deployment region (default: us-east-1)
- `AWS_S3_BUCKET`: Optional S3 bucket for documents
- `AWS_LOGS_GROUP`: CloudWatch logs group

**Application:**
- `AGENT_LOG_LEVEL`: INFO, DEBUG, WARNING
- `AGENT_TIMEOUT`: Request timeout in seconds
- `ENVIRONMENT`: dev, staging, prod

### Secrets Manager Integration

The deployment script automatically stores sensitive data in AWS Secrets Manager:

```bash
# View stored secrets
aws secretsmanager list-secrets --filters Key=name,Values=agentic-rag

# Retrieve a secret
aws secretsmanager get-secret-value --secret-id agentic-rag/openai-api-key
```

## Monitoring

### CloudWatch Logs
```bash
# View logs in real-time
aws logs tail /ecs/agentic-rag-agent --follow

# View last 100 lines
aws logs tail /ecs/agentic-rag-agent --max-items 100
```

### CloudWatch Alarms
- CPU utilization > 80%
- Database connections > 80
- RDS storage space alerts

## Cost Estimation

### RDS (db.t3.micro - eligible for free tier for 12 months)
- Storage: ~$0.23/month for 20GB
- Data transfer: ~$0 within region
- Backups: Included (7 day retention)

### ECS Fargate
- vCPU: ~$0.04 per vCPU per hour
- Memory: ~$0.009 per GB per hour
- Example (0.5 vCPU, 1GB RAM, 730 hours/month): ~$17/month

### ECR
- Storage: ~$0.10 per GB per month
- Data transfer: ~$0.02 per GB out

**Total estimated monthly cost (dev): $20-30**

## Troubleshooting

### AWS Credentials Issues
```bash
# Check current credentials
aws sts get-caller-identity

# Re-configure if needed
aws configure
```

### Docker Push Issues
```bash
# Verify ECR login
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ACCOUNT>.dkr.ecr.us-east-1.amazonaws.com

# Check image
docker images | grep agentic-rag
```

### RDS Connection Issues
```bash
# Test connection (requires psql)
psql -h <RDS_ENDPOINT> -U admin -d vectors_db

# Check security group
aws ec2 describe-security-groups --group-ids <SG_ID>
```

### ECS Task Failures
```bash
# View task logs
aws ecs describe-tasks --cluster agentic-rag --tasks <TASK_ARN>

# Check CloudWatch logs
aws logs tail /ecs/agentic-rag-agent
```

## Cleanup

To remove all AWS resources:

```bash
# Delete CloudFormation stack (includes RDS)
aws cloudformation delete-stack --stack-name agentic-rag-stack-dev

# Delete ECR images
aws ecr delete-repository --repository-name agentic-rag-agent --force

# Delete secrets
aws secretsmanager delete-secret --secret-id agentic-rag/openai-api-key --force-delete-without-recovery
aws secretsmanager delete-secret --secret-id agentic-rag/db/dev --force-delete-without-recovery

# Delete CloudWatch log group
aws logs delete-log-group --log-group-name /ecs/agentic-rag-agent
```

## Additional Resources

- [AWS CloudFormation Documentation](https://docs.aws.amazon.com/cloudformation/)
- [Amazon RDS PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_PostgreSQL.html)
- [pgvector Documentation](https://github.com/pgvector/pgvector)
- [Amazon ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [AWS Secrets Manager](https://docs.aws.amazon.com/secretsmanager/)

## Support

For issues:
1. Check CloudFormation events in AWS Console
2. Review CloudWatch logs
3. Verify AWS credentials: `aws sts get-caller-identity`
4. Check RDS performance insights
5. Review ECS task stopped reasons
