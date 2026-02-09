# Agentic RAG - AWS Agent Core Deployment Complete Guide

**Setup Date:** January 19, 2026  
**Status:** ✅ Ready for Deployment  
**AWS Account ID:** Configured  
**Region:** us-east-1 (default)

## 📋 What Has Been Set Up

I have prepared a complete AWS deployment infrastructure for your Agentic RAG application. Here's what's included:

### ✅ Core Infrastructure Components

1. **CloudFormation Template** (`cloudformation-rds.yaml`)
   - Automated RDS PostgreSQL 16 database creation with pgvector
   - Automated backups (7-day retention)
   - Enhanced CloudWatch monitoring
   - Database alarms (CPU, connections)
   - AWS Secrets Manager integration for credentials
   - VPC security group configuration

2. **Docker Configuration** 
   - Multi-stage optimized Dockerfile
   - Docker Compose configuration for local AWS RDS testing
   - ECS Fargate task definition (JSON)

3. **Deployment Scripts**
   - `deploy.sh` - Main automated deployment script (interactive + CLI modes)
   - `init-agent-core.sh` - Initial AWS setup and validation script

4. **Configuration Files**
   - `.env.aws.template` - Environment variables template
   - `ecs-task-definition.json` - ECS Fargate task configuration

5. **Documentation**
   - Comprehensive README with architecture diagrams
   - AWS_DEPLOYMENT_GUIDE.md - Detailed deployment instructions

---

## 🚀 Quick Start (3 Steps)

### Step 1: Verify AWS Configuration
```bash
aws sts get-caller-identity
# Output should show your AWS Account ID and ARN
```

Your current AWS setup:
- ✅ AWS CLI installed (v2.17.48)
- ✅ AWS credentials configured
- ✅ Default region: us-east-1

### Step 2: Update Environment Variables
```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/local-agentic-rag-agentcore

# Edit .env with your OpenAI API key (it should already be there)
nano .env
```

Ensure these are set:
```env
OPENAI_API_KEY=sk-your-key-here  # Critical!
AWS_REGION=us-east-1             # Default
```

### Step 3: Run Deployment
```bash
cd aws
chmod +x deploy.sh init-agent-core.sh  # Already done, but just in case

# Option A: Interactive menu (recommended for first time)
./deploy.sh menu

# Option B: Full automated deployment
./deploy.sh full

# Option C: Step-by-step with validation
./init-agent-core.sh       # Pre-flight checks
./deploy.sh check          # Verify prerequisites
./deploy.sh infra          # Deploy RDS
./deploy.sh ecr            # Setup ECR
./deploy.sh image          # Build & push Docker image
./deploy.sh secrets        # Store credentials
./deploy.sh init-db        # Initialize database
```

---

## 📊 What Each File Does

| File | Purpose |
|------|---------|
| `cloudformation-rds.yaml` | Infrastructure as Code - creates RDS, security groups, monitoring, backups |
| `Dockerfile` | Multi-stage Docker image optimized for production |
| `docker-compose-aws.yaml` | Local testing with AWS RDS database |
| `ecs-task-definition.json` | ECS Fargate container definition |
| `deploy.sh` | Main automated deployment script |
| `init-agent-core.sh` | AWS setup validation |
| `.env.aws.template` | Template for environment variables |
| `README.md` | Quick reference guide |

---

## 🏗️ Deployment Architecture

```
Your Local Machine
    │
    ├─→ AWS CloudFormation
    │       ├─→ RDS PostgreSQL 16
    │       ├─→ pgvector extension
    │       ├─→ Security Groups
    │       ├─→ Backups (7 days)
    │       ├─→ CloudWatch Monitoring
    │       └─→ Secrets Manager
    │
    ├─→ Amazon ECR (Container Registry)
    │       └─→ Docker Image Storage
    │
    ├─→ ECS Fargate
    │       └─→ Agent Container Runtime
    │
    ├─→ CloudWatch
    │       ├─→ Logs
    │       ├─→ Metrics
    │       └─→ Alarms
    │
    └─→ AWS Secrets Manager
            ├─→ OpenAI API Key
            └─→ Database Credentials
```

---

## 📋 Step-by-Step Deployment Instructions

### Prerequisites Check
```bash
# AWS CLI
aws --version
# Should be: aws-cli/2.17.48

# Docker
docker --version

# Python
python3 --version

# Credentials
aws sts get-caller-identity
```

### Full Automated Deployment

**Option 1: Interactive Menu** (Best for first-time)
```bash
cd local-agentic-rag-agentcore/aws
./deploy.sh
# Follow the interactive menu (options 1-7)
```

**Option 2: Automated (No interaction needed)**
```bash
cd local-agentic-rag-agentcore/aws
./deploy.sh full
# Runs: check → infra → ecr → image → secrets → init-db
# Estimated time: 10-15 minutes
```

**Option 3: Manual Step-by-Step** (For troubleshooting)
```bash
./deploy.sh check        # 1 min - Verify prerequisites
./deploy.sh infra        # 5-10 min - Create RDS database
./deploy.sh ecr          # 1 min - Create ECR repository
./deploy.sh image        # 3-5 min - Build Docker image
./deploy.sh secrets      # 1 min - Store API keys
./deploy.sh init-db      # Manual step after - Initialize pgvector
```

### After Deployment

The deployment script will output:
- ✅ RDS Endpoint (e.g., `agentic-rag-db-dev.c9akciq32.us-east-1.rds.amazonaws.com`)
- ✅ ECR URI (e.g., `123456789012.dkr.ecr.us-east-1.amazonaws.com/agentic-rag-agent`)
- ✅ Database name, user, port
- ✅ Secrets Manager ARNs

**Save these values!**

---

## 🔧 Configuration Details

### Database (RDS PostgreSQL)
```
Engine:        PostgreSQL 16
Instance Class: db.t3.micro (eligible for free tier)
Storage:       20 GB (auto-expand up to 1TB)
Backups:       Daily, 7-day retention
Monitoring:    Enhanced with CloudWatch
Port:          5432
Database Name: vectors_db
User:          admin
Password:      Your chosen password (in Secrets Manager)
Extension:     pgvector
```

### Application Settings
```
Agent Timeout:  30 seconds
Log Level:      INFO
Container CPU:  512 milli-CPUs (0.5 vCPU)
Container Mem:  1024 MB (1 GB)
```

### Security
- Passwords stored in AWS Secrets Manager (not in .env)
- API keys stored in AWS Secrets Manager
- Database password encrypted at rest
- Security group allows PostgreSQL (5432) from anywhere
  - ⚠️ In production, restrict to specific IPs/security groups
- IAM roles for least privilege access

---

## 💾 What Happens During Deployment

### 1. Check Prerequisites (30 seconds)
- Verifies AWS CLI is installed
- Checks AWS credentials
- Confirms Docker is available

### 2. Deploy Infrastructure (5-10 minutes)
- CloudFormation creates RDS instance
- Sets up security groups
- Configures backups and monitoring
- Creates Secrets Manager secret for database

### 3. Setup Container Registry (1 minute)
- Creates ECR repository
- Configures image scanning
- Sets up lifecycle policies

### 4. Build Docker Image (3-5 minutes)
- Downloads Python dependencies
- Optimizes image layers
- Tests image locally
- Pushes to ECR

### 5. Store Credentials (1 minute)
- OpenAI API Key → Secrets Manager
- Database credentials → Secrets Manager
- Creates IAM policies

### 6. Initialize Database (2-3 minutes)
- Creates pgvector extension
- Creates tables schema
- Sets up vector indexes

---

## 🧪 Testing After Deployment

### Test 1: Verify RDS Connection
```bash
# From your local machine
psql -h <RDS_ENDPOINT> -U admin -d vectors_db
# Enter password when prompted
# Should show: vectors_db=>

# If psql not installed:
# brew install postgresql@16
```

### Test 2: Run Local Agent with AWS RDS
```bash
cd local-agentic-rag-agentcore

# Export AWS RDS details
export DB_HOST=<your-rds-endpoint.rds.amazonaws.com>
export DB_PORT=5432
export DB_NAME=vectors_db
export DB_USER=admin
export OPENAI_API_KEY=sk-...

# Run agent
python agent.py
```

### Test 3: Check CloudWatch Logs
```bash
# View logs in real-time
aws logs tail /ecs/agentic-rag-agent --follow

# Or use AWS Console:
# CloudWatch → Log Groups → /ecs/agentic-rag-agent
```

---

## 📊 Estimated Costs

### Monthly Breakdown (US East 1 Region)

| Service | Instance | Monthly Cost |
|---------|----------|--------------|
| RDS PostgreSQL | db.t3.micro | ~$15-25* |
| RDS Storage | 20 GB | ~$5 |
| ECR Storage | 1-2 GB | ~$0.10-0.20 |
| ECS Fargate | 0.5 vCPU, 1 GB | ~$17 |
| CloudWatch Logs | ~100 GB/month | ~$50 |
| **Total** | | **~$87-95** |

*RDS free tier: First 12 months eligible for db.t3.micro

**Cost Optimization Tips:**
- Use db.t3.micro for dev/test
- Delete non-production stacks when not in use
- Use Fargate Spot for non-critical workloads (-70% cost)
- Archive old CloudWatch logs to S3

---

## 🛠️ Troubleshooting

### Issue 1: AWS Credentials Not Found
```bash
# Check credentials
aws sts get-caller-identity

# If fails, configure:
aws configure

# Verify again
aws sts get-caller-identity
```

### Issue 2: CloudFormation Stack Fails
```bash
# Check stack events
aws cloudformation describe-stack-events \
  --stack-name agentic-rag-stack-dev \
  --region us-east-1

# View detailed error
aws cloudformation describe-stacks \
  --stack-name agentic-rag-stack-dev \
  --query 'Stacks[0].StackStatusReason'
```

### Issue 3: Docker Build Fails
```bash
# Clear build cache
docker system prune -a

# Rebuild without cache
docker build --no-cache -f aws/Dockerfile -t agentic-rag-agent ..
```

### Issue 4: RDS Connection Timeout
```bash
# Check security group
aws ec2 describe-security-groups \
  --filters Name=group-name,Values=*agentic-rag*

# Check if RDS is publicly accessible
aws rds describe-db-instances \
  --db-instance-identifier agentic-rag-db-dev \
  --query 'DBInstances[0].PubliclyAccessible'
```

### Issue 5: Secrets Manager Access Denied
```bash
# Check IAM permissions
aws secretsmanager get-secret-value \
  --secret-id agentic-rag/openai-api-key

# List available secrets
aws secretsmanager list-secrets
```

---

## 📝 Important Notes

### Security Considerations
1. ⚠️ The RDS security group allows access from anywhere (0.0.0.0/0)
   - In production: Restrict to specific IPs or security groups
   - Use: `sg-xxxxxx` instead of `0.0.0.0/0`

2. ⚠️ Database password should be strong
   - Minimum 8 characters
   - Include uppercase, lowercase, numbers, special characters

3. ✅ API keys are stored in Secrets Manager (not in code)

### Backup Strategy
- Automatic daily backups (7-day retention)
- Consider manual exports for important data
- Test restore procedures regularly

### Monitoring
- CPU alarms at 80% utilization
- Database connection alarms at 80 connections
- CloudWatch logs for application debugging
- RDS Performance Insights available in AWS Console

---

## 🔄 Updating Deployment

### Update Docker Image
```bash
cd aws

# Edit code or requirements if needed
# Then rebuild and push
./deploy.sh image

# Redeploy ECS task with new image version
```

### Update Database
```bash
# Connect via psql
psql -h <RDS_ENDPOINT> -U admin -d vectors_db

# Or run migrations
python init_db.py --host=<RDS_ENDPOINT> --user=admin --password=<PASSWORD>
```

### Update Environment Variables
```bash
# Edit .env
nano .env

# For ECS tasks: Update task definition via AWS Console
# Then update service with new task definition version
```

---

## 🗑️ Cleanup / Teardown

### Delete Everything (⚠️ This is irreversible)
```bash
# Delete CloudFormation stack (includes RDS, backups)
aws cloudformation delete-stack --stack-name agentic-rag-stack-dev

# Delete ECR images
aws ecr delete-repository --repository-name agentic-rag-agent --force

# Delete secrets
aws secretsmanager delete-secret \
  --secret-id agentic-rag/openai-api-key \
  --force-delete-without-recovery

aws secretsmanager delete-secret \
  --secret-id agentic-rag/db/dev \
  --force-delete-without-recovery

# Delete CloudWatch logs
aws logs delete-log-group --log-group-name /ecs/agentic-rag-agent
```

### Keep RDS but Delete App (Temporary)
```bash
# Just delete CloudFormation stack
aws cloudformation delete-stack --stack-name agentic-rag-stack-dev
# RDS can be separated into a different stack if needed
```

---

## 📚 Additional Resources

- [AWS CloudFormation Docs](https://docs.aws.amazon.com/cloudformation/)
- [Amazon RDS PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_PostgreSQL.html)
- [pgvector GitHub](https://github.com/pgvector/pgvector)
- [Amazon ECS Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/launch_types.html)
- [AWS Secrets Manager](https://docs.aws.amazon.com/secretsmanager/)
- [AWS CLI Reference](https://docs.aws.amazon.com/cli/latest/)

---

## ✅ Deployment Checklist

- [ ] AWS CLI configured with credentials
- [ ] OpenAI API key added to .env
- [ ] Reviewed `.env.aws.template` settings
- [ ] Run `./deploy.sh full` or follow step-by-step
- [ ] Note RDS endpoint and credentials
- [ ] Test database connection with psql
- [ ] Run agent.py and test with AWS RDS
- [ ] Check CloudWatch logs for errors
- [ ] Set up monitoring alerts
- [ ] Document RDS endpoint and credentials in secure location

---

## 🎯 Next Steps

1. **Run Initial Setup:**
   ```bash
   cd local-agentic-rag-agentcore/aws
   ./init-agent-core.sh
   ```

2. **Deploy Infrastructure:**
   ```bash
   ./deploy.sh full
   # Or use interactive: ./deploy.sh
   ```

3. **Test Connection:**
   ```bash
   psql -h <RDS_ENDPOINT> -U admin -d vectors_db
   ```

4. **Initialize Agent (Manual):**
   ```bash
   cd ..
   python init_db.py
   ```

5. **Run Agent Locally:**
   ```bash
   python agent.py
   ```

6. **Deploy to ECS Fargate** (Optional):
   - Use AWS Console to create ECS cluster
   - Create service with the task definition
   - Configure auto-scaling

---

## 📞 Support & Troubleshooting

For issues, check in this order:
1. CloudFormation events: `aws cloudformation describe-stack-events --stack-name agentic-rag-stack-dev`
2. RDS status: `aws rds describe-db-instances --db-instance-identifier agentic-rag-db-dev`
3. ECR images: `aws ecr describe-images --repository-name agentic-rag-agent`
4. Secrets: `aws secretsmanager list-secrets`
5. CloudWatch logs: `aws logs tail /ecs/agentic-rag-agent`

---

**Generated:** January 19, 2026  
**Status:** ✅ Ready to Deploy  
**Next Action:** Run `./aws/deploy.sh full` or `./aws/init-agent-core.sh`
