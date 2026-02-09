# Weather Agent - Deployment Checklist

## Pre-Deployment Verification

### Local Testing
- [ ] Python 3.11+ installed
- [ ] Requirements installed (`pip install -r requirements.txt`)
- [ ] .env file created with all credentials
- [ ] verify-setup.sh passes all checks
- [ ] Interactive agent works (`bash start-dev.sh`)
- [ ] API server responds (`bash start-api.sh`)
- [ ] Test queries work and return valid responses
- [ ] No error logs in agent output

### AWS Account Setup
- [ ] AWS account created
- [ ] Bedrock enabled in AWS account
- [ ] AWS CLI installed and configured
- [ ] AWS credentials valid (`aws sts get-caller-identity`)
- [ ] IAM permissions for ECR, ECS, CloudFormation
- [ ] CloudWatch access available
- [ ] S3 bucket for CloudFormation templates (optional)

### API Keys & Credentials
- [ ] OpenWeatherMap API key obtained (https://openweathermap.org/api)
- [ ] API key tested and working
- [ ] AWS Access Key ID obtained
- [ ] AWS Secret Access Key obtained
- [ ] Both AWS credentials in .env
- [ ] No credentials in .env.example
- [ ] .env not committed to git

### Docker/Container Setup
- [ ] Docker installed (`docker --version`)
  - OR Podman installed (`podman --version`)
- [ ] Docker daemon running
- [ ] Docker login credentials available (for ECR)

---

## Deployment Steps

### Step 1: Prepare Artifacts

- [ ] Clone/navigate to project directory
- [ ] Verify all source files present
  - [ ] agent.py
  - [ ] api_server.py
  - [ ] requirements.txt
  - [ ] .env (with values)
  - [ ] aws/Dockerfile
  - [ ] aws/deploy.sh
  - [ ] aws/cloudformation-template.yaml

- [ ] Update .env with production values
  - [ ] WEATHER_API_KEY
  - [ ] AWS_REGION (e.g., us-east-1)
  - [ ] AWS_ACCESS_KEY_ID
  - [ ] AWS_SECRET_ACCESS_KEY
  - [ ] BEDROCK_MODEL_ID

### Step 2: Build Docker Image

```bash
cd aws
docker build -t weather-agent:latest .
```

- [ ] Build completes without errors
- [ ] Image created successfully
- [ ] Image size reasonable (~500MB)

### Step 3: Test Docker Locally

```bash
docker run -p 8000:8000 \
  --env-file ../.env \
  weather-agent:latest
```

- [ ] Container starts
- [ ] Health endpoint responds
- [ ] Weather queries work
- [ ] No errors in logs
- [ ] Container stops cleanly (Ctrl+C)

### Step 4: Deploy to AWS

```bash
bash deploy.sh dev us-east-1
```

The script will:
- [ ] Create ECR repository
- [ ] Push Docker image to ECR
- [ ] Store secrets in Secrets Manager
- [ ] Deploy CloudFormation stack
- [ ] Create ECS cluster
- [ ] Create ECS service
- [ ] Setup Application Load Balancer
- [ ] Configure health checks
- [ ] Setup CloudWatch logs

### Step 5: Verify Deployment

```bash
# Check CloudFormation stack
aws cloudformation describe-stacks \
  --stack-name weather-agent-dev \
  --region us-east-1
```

- [ ] Stack status is CREATE_COMPLETE
- [ ] All resources created
- [ ] Outputs available

### Step 6: Verify ECS Service

```bash
# Check service status
aws ecs describe-services \
  --cluster weather-agent-dev \
  --services weather-agent-dev \
  --region us-east-1
```

- [ ] Service status is ACTIVE
- [ ] Desired count matches running count
- [ ] Tasks are healthy
- [ ] No deployment errors

### Step 7: Test Load Balancer

```bash
# Get Load Balancer URL
aws cloudformation describe-stacks \
  --stack-name weather-agent-dev \
  --region us-east-1 \
  --query 'Stacks[0].Outputs'
```

- [ ] Copy LoadBalancerURL
- [ ] Test health endpoint
  ```bash
  curl http://<LoadBalancerURL>/health
  ```
- [ ] Test weather endpoint
  ```bash
  curl "http://<LoadBalancerURL>/weather/London"
  ```
- [ ] Test agent query
  ```bash
  curl -X POST http://<LoadBalancerURL>/query \
    -H "Content-Type: application/json" \
    -d '{"query": "Weather in London?"}'
  ```

---

## Post-Deployment Verification

### Monitoring

- [ ] CloudWatch logs available
  ```bash
  aws logs tail /ecs/weather-agent-dev --follow
  ```

- [ ] Logs show no errors
- [ ] API requests being processed
- [ ] Bedrock calls successful

### Performance Checks

- [ ] Response time < 5 seconds
- [ ] CPU utilization reasonable
- [ ] Memory usage stable
- [ ] No task restarts

### Functionality Tests

- [ ] Current weather endpoint works
- [ ] Forecast endpoint works
- [ ] Agent query endpoint works
- [ ] All three major cities tested
- [ ] Error handling works
- [ ] Rate limiting respected

### Security Checks

- [ ] No API keys in logs
- [ ] Secrets Manager contains credentials
- [ ] IAM roles properly scoped
- [ ] Security groups restrict access
- [ ] HTTPS ready (ALB)

---

## Scaling Configuration

### Horizontal Scaling

```bash
# Update desired count
aws ecs update-service \
  --cluster weather-agent-dev \
  --service weather-agent-dev \
  --desired-count 3 \
  --region us-east-1
```

- [ ] Desired count updated
- [ ] New tasks starting
- [ ] Load balancer distributing traffic
- [ ] All tasks healthy

### Vertical Scaling

Update task definition CPU/memory in CloudFormation:
- [ ] Update cloudformation-template.yaml (Cpu, Memory)
- [ ] Redeploy stack
- [ ] Verify new resource allocation

---

## Production Readiness

### Code Quality
- [ ] Code reviewed
- [ ] Error handling complete
- [ ] Logging comprehensive
- [ ] Comments documented

### Documentation
- [ ] README.md complete
- [ ] SETUP_GUIDE.md comprehensive
- [ ] CLI_REFERENCE.md detailed
- [ ] API_REFERENCE.md complete
- [ ] Runbooks available

### Backup & Recovery
- [ ] CloudFormation template backed up
- [ ] Environment variables documented
- [ ] Disaster recovery plan in place
- [ ] Rollback procedure documented

### Compliance
- [ ] Data retention policy set (30 days)
- [ ] Access logs enabled
- [ ] Encryption at rest enabled
- [ ] Encryption in transit enabled
- [ ] Data classification documented

---

## Rollback Plan

If deployment fails:

### Option 1: CloudFormation Rollback
```bash
aws cloudformation update-stack \
  --stack-name weather-agent-dev \
  --use-previous-template \
  --region us-east-1
```

### Option 2: Manual Rollback
```bash
# Update service with previous image
aws ecs update-service \
  --cluster weather-agent-dev \
  --service weather-agent-dev \
  --force-new-deployment \
  --region us-east-1
```

### Option 3: Full Stack Deletion
```bash
# Delete stack (last resort)
aws cloudformation delete-stack \
  --stack-name weather-agent-dev \
  --region us-east-1
```

- [ ] Rollback procedure tested
- [ ] Data recovery plan in place
- [ ] Notification system configured

---

## Cost Verification

- [ ] CloudFormation stack created successfully
- [ ] CloudWatch billing enabled
- [ ] Cost monitoring dashboard setup
- [ ] Budget alerts configured

Estimated monthly cost:
- [ ] Bedrock: $2-5
- [ ] ECS: $8-12
- [ ] ALB: $16
- [ ] CloudWatch: $5
- [ ] Data: $1-3
- [ ] **Total**: ~$30-40

---

## Sign-Off

### Deployment Team
- [ ] Deployment manager sign-off
- [ ] DevOps lead approval
- [ ] Security review complete

### Production Readiness
- [ ] All checks passed
- [ ] No outstanding issues
- [ ] Team trained on runbooks
- [ ] On-call rotation established

### Documentation
- [ ] Deployment documented
- [ ] Issues documented
- [ ] Lessons learned captured
- [ ] Runbooks updated

---

## Post-Deployment Tasks

- [ ] Monitor for 24 hours
- [ ] Verify no unusual errors
- [ ] Check cost tracking
- [ ] Update project status
- [ ] Schedule production review
- [ ] Plan next improvements

---

## Contacts & Escalation

| Role | Contact | Phone |
|------|---------|-------|
| Deployment Lead | - | - |
| DevOps Engineer | - | - |
| Security Lead | - | - |
| AWS Support | aws-support@company.com | 1-800-xxx-xxxx |

---

**Deployment Date**: _______________
**Deployed By**: _______________
**Reviewed By**: _______________
**Approved By**: _______________

---

**Last Updated:** February 2, 2026
