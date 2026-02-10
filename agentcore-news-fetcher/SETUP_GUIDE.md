# AgentCore News Fetcher - Complete Setup Guide

## Project Overview

This is an enterprise-grade AWS Bedrock agent that fetches and aggregates news from multiple sources without requiring authentication. It's designed for:

- ✅ **Learning**: Understand AgentCore + Bedrock patterns
- ✅ **Prototyping**: Test agent capabilities
- ✅ **Testing**: Validate tool-use implementations
- ✅ **Production Ready**: Deploy to AWS with proper scaling

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Local Development](#local-development)
3. [Podman Setup (M1 Mac)](#podman-setup-m1-mac)
4. [AWS Deployment](#aws-deployment)
5. [Verification](#verification)
6. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### System Requirements

| Component | Version | Purpose |
|-----------|---------|---------|
| Python | 3.11+ | Runtime |
| pip | Latest | Package manager |
| AWS CLI | 2.0+ | Cloud deployment |
| Git | 2.30+ | Version control |
| curl/wget | Latest | HTTP testing |

### AWS Requirements

1. **AWS Account** with access to:
   - AWS Bedrock (Claude models)
   - AWS Lambda
   - AWS API Gateway
   - AWS IAM
   - AWS CloudWatch

2. **IAM Permissions**:
   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Effect": "Allow",
         "Action": [
           "bedrock:InvokeModel",
           "bedrock:ListFoundationModels"
         ],
         "Resource": "*"
       },
       {
         "Effect": "Allow",
         "Action": [
           "lambda:CreateFunction",
           "lambda:UpdateFunction",
           "lambda:DeleteFunction",
           "lambda:InvokeFunction"
         ],
         "Resource": "arn:aws:lambda:*:*:function/news-*"
       },
       {
         "Effect": "Allow",
         "Action": [
           "apigateway:*",
           "iam:CreateRole",
           "iam:PutRolePolicy",
           "iam:GetRole",
           "logs:*"
         ],
         "Resource": "*"
       }
     ]
   }
   ```

3. **Bedrock Model Access**:
   - Login to AWS Console
   - Go to Bedrock → Model Access
   - Enable: `anthropic.claude-3-5-sonnet-20241022`

---

## Local Development

### Step 1: Clone & Setup

```bash
# Navigate to workspace
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag

# Create virtual environment
python3.11 -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# Navigate to project
cd agentcore-news-fetcher

# Install dependencies
pip install --upgrade pip
pip install -r requirements.txt
```

### Step 2: Configure AWS

```bash
# Check existing credentials
cat ~/.aws/credentials

# If not configured, run:
aws configure

# Verify credentials
aws sts get-caller-identity
```

Expected output:
```json
{
  "UserId": "AIDAXXXXXXXX",
  "Account": "123456789012",
  "Arn": "arn:aws:iam::123456789012:user/your-username"
}
```

### Step 3: Verify Setup

```bash
# Run verification script
python verify_setup.py

# Expected output:
# 📊 Summary
# ✅ PASS: Imports
# ✅ PASS: AWS Credentials
# ✅ PASS: Bedrock Access
# ✅ PASS: News Tools
# ✅ PASS: Environment
# ✅ PASS: Docker/Podman
```

### Step 4: Test the Agent

```bash
# Simple test
python agent.py "Get me the latest technology news"

# Expected output should include news articles and summary
```

### Step 5: Start API Server

```bash
# Terminal 1: Start server
python -m uvicorn api_server:app --reload --port 8000

# Terminal 2: Test health endpoint
curl http://localhost:8000/health

# Terminal 2: Fetch news
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me trending tech stories","max_iterations":10}'

# View API docs
# Open: http://localhost:8000/docs
```

---

## Podman Setup (M1 Mac)

### Step 1: Install Podman

```bash
# Install via Homebrew
brew install podman

# Initialize machine
podman machine init

# Start machine
podman machine start

# Verify installation
podman --version
podman ps
```

### Step 2: Setup Docker Compose (Optional)

```bash
# Install Podman Compose
pip install podman-compose

# Or use Docker Compose (compatible with Podman)
brew install docker-compose
```

### Step 3: Build and Run

```bash
# Navigate to project
cd agentcore-news-fetcher

# Build image
podman build -t news-agent:latest .

# Run container
podman run -p 8000:8000 \
  -v ~/.aws:/root/.aws:ro \
  -e AWS_REGION=us-east-1 \
  news-agent:latest

# Or use docker-compose
podman-compose up --build

# In another terminal, test
curl http://localhost:8000/health
```

### Step 4: Development Workflow

```bash
# View logs
podman-compose logs -f

# Stop services
podman-compose down

# Rebuild after code changes
podman-compose up --build

# Remove all artifacts
podman-compose down --rmi all
podman system prune -a
```

### Troubleshooting Podman

```bash
# Check if machine is running
podman machine list

# Start machine
podman machine start

# Stop machine
podman machine stop

# Reset machine
podman machine rm
podman machine init
podman machine start
```

---

## AWS Deployment

### Step 1: Prepare for Deployment

```bash
# Verify AWS CLI
aws --version

# Verify credentials
aws sts get-caller-identity

# Check Bedrock availability
aws bedrock list-foundation-models --region us-east-1 | head -20
```

### Step 2: Deploy Using Script (Recommended)

```bash
# Make script executable
chmod +x deploy.sh

# Run deployment
./deploy.sh

# Expected output:
# 🎉 Deployment complete!
# 📊 Lambda Function:
#    Name: news-fetcher-agent
# 🌐 API Gateway:
#    API ID: xxxxxxxx
#    Base URL: https://xxxxxxxx.execute-api.us-east-1.amazonaws.com/prod
```

### Step 3: Deploy API Gateway

```bash
# Get API ID from deploy output
export API_ID="xxxxxxxx"

# Create deployment
aws apigateway create-deployment \
  --rest-api-id $API_ID \
  --stage-name prod

# Get endpoint URL
export API_URL="https://$API_ID.execute-api.us-east-1.amazonaws.com/prod"
echo $API_URL
```

### Step 4: Test AWS Deployment

```bash
# Health check
curl $API_URL/

# Fetch news
curl -X POST $API_URL/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest news"}'

# Or invoke Lambda directly
aws lambda invoke \
  --function-name news-fetcher-agent \
  --payload '{"message":"Get tech news"}' \
  response.json
cat response.json
```

### Step 5: Monitor Deployment

```bash
# View Lambda logs
aws logs tail /aws/lambda/news-fetcher-agent --follow

# Check function details
aws lambda get-function --function-name news-fetcher-agent

# View metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=news-fetcher-agent \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum

# View costs (CloudWatch → Billing)
aws ce get-cost-and-usage \
  --time-period Start=$(date -u -d '1 day ago' +%Y-%m-%d),End=$(date -u +%Y-%m-%d) \
  --granularity DAILY \
  --filter file://cost-filter.json \
  --metrics BlendedCost
```

---

## Verification

### Comprehensive Verification Script

```bash
# Run all checks
python verify_setup.py

# Checks included:
# - Python dependencies
# - AWS credentials
# - Bedrock model access
# - News source connectivity
# - Docker/Podman installation
```

### Manual Verification

```bash
# 1. Check imports
python -c "from agent import NewsAgent; print('✅ Agent imports OK')"

# 2. Test AWS access
python -c "import boto3; sts = boto3.client('sts'); print(sts.get_caller_identity())"

# 3. Test news sources
python -c "from agent_tool import fetch_google_news; import pprint; pprint.pprint(fetch_google_news('AI', max_items=2))"

# 4. Test agent
python agent.py "Get me the latest news"

# 5. Test API
python -m uvicorn api_server:app &
sleep 2
curl http://localhost:8000/health
curl -X POST http://localhost:8000/news -d '{"message":"news"}'
```

---

## Project Files Reference

```
agentcore-news-fetcher/
├── agent.py                    # Main agent logic
├── agent_tool.py              # News fetching tools
├── api_server.py              # FastAPI REST server
├── verify_setup.py            # Setup verification script
├── requirements.txt           # Python dependencies
├── Dockerfile                 # Container image
├── docker-compose.yaml        # Local Podman setup
├── deploy.sh                  # AWS deployment script
├── .env.example               # Environment template
├── .gitignore                 # Git ignore patterns
├── START_HERE.md              # Quick start guide
├── README.md                  # Full documentation
├── QUICKSTART.md              # Common commands
└── SETUP_GUIDE.md            # This file
```

---

## Configuration Reference

### Environment Variables

```bash
# AWS
AWS_REGION=us-east-1
AWS_PROFILE=default

# Model
MODEL_ID=anthropic.claude-3-5-sonnet-20241022

# Server
HOST=0.0.0.0
PORT=8000

# Logging
LOG_LEVEL=INFO
LOG_FORMAT=text

# Agent
MAX_ITERATIONS=10
MAX_TOKENS=4096
```

### AWS Configuration

```bash
# View current configuration
cat ~/.aws/config
cat ~/.aws/credentials

# Switch profile
export AWS_PROFILE=production

# Change region
export AWS_REGION=eu-west-1

# Get caller identity
aws sts get-caller-identity
```

---

## Troubleshooting Reference

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| `ImportError: No module named 'boto3'` | Missing dependencies | `pip install -r requirements.txt` |
| `ValidationException: Could not invoke model` | Wrong region/model | Check AWS_REGION and model ID |
| `Access Denied` | Wrong IAM policy | Add `bedrock:InvokeModel` permission |
| `ConnectionError` | Network issue | Check internet, increase timeout |
| `Podman not found` | Not installed | `brew install podman` |

### Debug Commands

```bash
# Enable debug logging
export LOG_LEVEL=DEBUG
python agent.py "test"

# Check AWS configuration
aws configure list

# List available Bedrock models
aws bedrock list-foundation-models --region us-east-1

# Check Lambda function
aws lambda get-function --function-name news-fetcher-agent

# View function logs
aws logs tail /aws/lambda/news-fetcher-agent --follow

# Test Lambda invocation
aws lambda invoke \
  --function-name news-fetcher-agent \
  --log-type Tail \
  --payload '{"message":"test"}' \
  response.json
cat response.json
```

---

## Next Steps

After successful setup:

1. **Explore the Code**
   - Understand agent loop in `agent.py`
   - Review tools in `agent_tool.py`
   - Check API server in `api_server.py`

2. **Test Different Queries**
   - Technology news
   - Business news
   - Multiple categories

3. **Add New Features**
   - Custom news sources
   - Sentiment analysis
   - Article summarization
   - Database caching

4. **Deploy Variations**
   - Different models (Haiku, Opus)
   - ECS/EKS deployment
   - Multi-region setup
   - CI/CD pipeline

5. **Production Hardening**
   - Add authentication
   - Implement rate limiting
   - Set up monitoring
   - Add error handling

---

## Support & Resources

- **AWS Bedrock**: https://docs.aws.amazon.com/bedrock/
- **Claude API**: https://docs.anthropic.com/
- **FastAPI**: https://fastapi.tiangolo.com/
- **Podman**: https://podman.io/
- **AWS CLI**: https://aws.amazon.com/cli/

---

## File Checklist

After setup, you should have:

- [ ] Python virtual environment (`venv/`)
- [ ] Dependencies installed from `requirements.txt`
- [ ] AWS credentials configured (`~/.aws/credentials`)
- [ ] Bedrock model access enabled
- [ ] `verify_setup.py` passes all checks
- [ ] Agent works locally: `python agent.py "test"`
- [ ] API server runs: `python -m uvicorn api_server:app`
- [ ] (Optional) Podman running: `podman ps`
- [ ] (Optional) AWS deployed: `./deploy.sh` completed

---

**Setup Complete!** 🎉

You're ready to:
```bash
# Option 1: Run locally
python agent.py "Get me the latest news"

# Option 2: Run API server
python -m uvicorn api_server:app --reload

# Option 3: Run with Podman
podman-compose up

# Option 4: Deploy to AWS
./deploy.sh
```

Last updated: February 2026
