# Weather Agent - Detailed Setup Guide

## 📋 Prerequisites

### Required
- **Python 3.11+**
- **AWS Account** with Bedrock access
- **OpenWeatherMap API Key** (free)

### Optional
- Docker or Podman (for containerization)
- AWS CLI (for AWS deployment)

---

## 🚀 Installation Steps

### Step 1: Get OpenWeatherMap API Key

**Free Tier includes:**
- Current weather
- 5-day forecast
- 1,000 calls/day

**Steps:**
1. Visit: https://openweathermap.org/api
2. Click "Sign Up"
3. Create free account
4. Go to API keys section
5. Copy your API key
6. Save to .env file

---

### Step 2: Configure AWS Credentials

#### Option A: Using AWS CLI
```bash
# Configure AWS
aws configure

# Enter:
# - AWS Access Key ID
# - AWS Secret Access Key
# - Default region: us-east-1
# - Default format: json

# Verify
aws sts get-caller-identity
```

#### Option B: Manual Configuration
```bash
# Create ~/.aws/credentials file
[default]
aws_access_key_id = YOUR_ACCESS_KEY
aws_secret_access_key = YOUR_SECRET_KEY

# Create ~/.aws/config file
[default]
region = us-east-1
output = json
```

---

### Step 3: Enable Bedrock Access

```bash
# Check Bedrock availability
aws bedrock list-foundation-models --region us-east-1

# If error, may need to enable in AWS Console:
# 1. Go to AWS Bedrock console
# 2. Click "Get started"
# 3. Enable Anthropic Claude models
```

---

### Step 4: Project Setup

```bash
# 1. Navigate to project
cd stands-agentcore-weather-api

# 2. Copy environment template
cp .env.example .env

# 3. Edit .env with your values
# Edit: WEATHER_API_KEY, AWS credentials

# 4. Verify setup
bash verify-setup.sh

# Output should show:
# ✓ Python 3.11+
# ✓ pip installed
# ✓ AWS CLI configured
# ✓ .env file exists with API key
# ✓ requirements.txt found
```

---

## 🏃 Running the Agent

### Quick Start
```bash
# Start interactive agent
bash start-dev.sh

# Try queries:
# Q: "What's the weather in London?"
# Q: "5-day forecast for Tokyo?"
# Q: "Compare NYC and LA weather"
```

### Start API Server
```bash
# Terminal 1: Start server
bash start-api.sh

# Terminal 2: Test endpoints
curl http://localhost:8000/health
curl http://localhost:8000/weather/London
```

---

## 🐳 Docker Deployment (Local)

### Build Image
```bash
cd aws
docker build -t weather-agent:latest .
```

### Run Container
```bash
docker run -p 8000:8000 \
  --env-file ../.env \
  weather-agent:latest
```

### Access
```bash
curl http://localhost:8000/health
```

---

## ☁️ AWS Deployment

### Prerequisites
```bash
# AWS CLI installed
aws --version

# AWS credentials configured
aws sts get-caller-identity

# Docker installed
docker --version

# ECR access
aws ecr describe-repositories --region us-east-1
```

### Deployment Steps

#### 1. Prepare Secrets
```bash
# Store API key in Secrets Manager
aws secretsmanager create-secret \
  --name weather-agent/api-key \
  --secret-string "your-openweathermap-key" \
  --region us-east-1
```

#### 2. Deploy Infrastructure
```bash
cd aws
bash deploy.sh dev us-east-1

# The script will:
# - Create ECR repository
# - Build Docker image
# - Push to ECR
# - Deploy CloudFormation stack
# - Create ECS service
# - Setup load balancer
```

#### 3. Get Service URL
```bash
aws cloudformation describe-stacks \
  --stack-name weather-agent-dev \
  --region us-east-1 \
  --query 'Stacks[0].Outputs'
```

#### 4. Test Deployment
```bash
# Get load balancer URL from above
curl http://<LOAD_BALANCER_URL>/health
curl http://<LOAD_BALANCER_URL>/weather/London
```

---

## 📊 Configuration Options

### API Configuration

| Variable | Default | Options |
|----------|---------|---------|
| AWS_REGION | us-east-1 | Any AWS region |
| BEDROCK_MODEL_ID | claude-3-sonnet | See Bedrock docs |
| WEATHER_API_BASE_URL | openweathermap | Configured endpoint |
| API_PORT | 8000 | Any available port |

### Weather Units

| Units | Description |
|-------|-------------|
| metric | Celsius, m/s (default) |
| imperial | Fahrenheit, mph |

---

## 🔧 Troubleshooting

### Python Issues
```bash
# Check Python version
python3 --version  # Should be 3.11+

# Recreate virtual environment
rm -rf .venv
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### AWS Issues
```bash
# Check AWS credentials
aws sts get-caller-identity

# Reconfigure
aws configure --profile default

# Check region
aws configure get region
```

### Bedrock Issues
```bash
# Test Bedrock access
aws bedrock list-foundation-models --region us-east-1

# Check model availability
aws bedrock describe-model \
  --model-identifier anthropic.claude-3-sonnet-20240229-v1:0 \
  --region us-east-1
```

### Weather API Issues
```bash
# Test API key
curl "https://api.openweathermap.org/data/2.5/weather?q=London&appid=YOUR_KEY"

# Check rate limits
# Visit: https://openweathermap.org/api/calls
```

---

## 📈 Scaling & Monitoring

### Scale ECS Service
```bash
# Increase task count to 3
aws ecs update-service \
  --cluster weather-agent-dev \
  --service weather-agent-dev \
  --desired-count 3 \
  --region us-east-1
```

### Monitor Logs
```bash
# Stream logs
aws logs tail /ecs/weather-agent-dev --follow --region us-east-1

# Get specific time range
aws logs get-log-events \
  --log-group-name /ecs/weather-agent-dev \
  --log-stream-name ecs/weather-agent/... \
  --start-time $(date -d '1 hour ago' +%s)000 \
  --region us-east-1
```

### CloudWatch Metrics
```bash
# View CPU utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=weather-agent-dev \
  --start-time 2026-02-01T00:00:00Z \
  --end-time 2026-02-02T00:00:00Z \
  --period 300 \
  --statistics Average \
  --region us-east-1
```

---

## 🔒 Security Best Practices

### 1. Secrets Management
```bash
# Store all secrets in Secrets Manager
aws secretsmanager create-secret \
  --name weather-agent/api-key \
  --secret-string $WEATHER_API_KEY
```

### 2. IAM Roles
- ECSTaskExecutionRole: Read secrets, push logs
- ECSTaskRole: Invoke Bedrock, call APIs

### 3. Network Security
- VPC with public subnets
- Security group restricts traffic to port 8000
- Load balancer handles SSL/TLS

### 4. API Key Protection
- Never commit .env to git
- Use .gitignore
- Rotate keys regularly

---

## 💰 Cost Management

### Cost Breakdown
- **Bedrock**: $0.15 per 1K input tokens, $0.60 per 1K output tokens
- **ECS**: ~$0.0432/hour per task (on-demand)
- **ALB**: $0.0225/hour + data charges
- **Data Transfer**: $0.02-0.15 per GB

### Cost Optimization Tips
1. Use Bedrock on-demand pricing
2. Set CloudWatch retention to 30 days
3. Use auto-scaling for variable load
4. Cache frequently requested locations
5. Use spot instances for non-critical workloads

---

## 📚 Additional Resources

- [Strands AgentCore Docs](https://github.com/Strands-Systems/strands-agents)
- [AWS Bedrock Documentation](https://docs.aws.amazon.com/bedrock/)
- [OpenWeatherMap API](https://openweathermap.org/api)
- [AWS ECS Best Practices](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/)
- [CloudFormation Reference](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/)

---

## ✅ Verification Checklist

- [ ] Python 3.11+ installed
- [ ] AWS credentials configured
- [ ] OpenWeatherMap API key obtained
- [ ] .env file created and populated
- [ ] verify-setup.sh passes all checks
- [ ] Agent starts successfully
- [ ] Test query works in CLI
- [ ] API server responds on localhost:8000
- [ ] AWS deployment script completes
- [ ] CloudFormation stack created
- [ ] ECS service running with healthy tasks
- [ ] Load balancer responds to requests

---

**Last Updated:** February 2, 2026
