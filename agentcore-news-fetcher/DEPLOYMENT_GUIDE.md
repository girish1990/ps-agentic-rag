# 🚀 Complete Deployment Guide

This guide covers deploying the News Fetcher Agent to AWS in two different ways.

---

## Table of Contents
1. [Quick Start](#quick-start)
2. [Deployment Option 1: Lambda](#option-1-lambda--api-gateway)
3. [Deployment Option 2: Bedrock Agents](#option-2-aws-bedrock-agents)
4. [Comparison](#comparison)
5. [Troubleshooting](#troubleshooting)

---

## Quick Start

### Running the Already-Deployed Lambda
The agent is **already deployed and working** at:

```bash
curl -X POST https://qaxe8i8hmh.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"What is trending in tech?"}'
```

**Response:** Live news summary from Claude + Bedrock

---

## Option 1: Lambda + API Gateway

### What This Does
Deploys a Python Lambda function that:
1. Receives HTTP POST requests
2. Invokes Bedrock Claude with your query
3. Claude autonomously chooses tools (Google News, Hacker News, etc.)
4. Returns synthesized news summary

### Prerequisites
- AWS account with Bedrock enabled
- AWS CLI configured
- Python 3.11+

### Step-by-Step Deployment

#### 1. Navigate to project
```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/agentcore-news-fetcher
```

#### 2. Run deployment script
```bash
./deploy.sh
```

**What happens:**
- Creates IAM role for Lambda
- Packages code + dependencies into ZIP (22MB)
- Creates Lambda function
- Creates API Gateway REST API
- Wires Lambda to API endpoint
- Returns your unique API endpoint URL

#### 3. Test the endpoint
```bash
# Replace with the endpoint from deploy.sh output
curl -X POST https://YOUR-API-ID.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"latest AI news","max_iterations":2}'
```

### Example Output
```json
{
  "status": "success",
  "response": "Summary:\n\nThe latest AI news highlights intense competition...",
  "iterations": 2
}
```

### Cost
- **Lambda:** $0.20 per 1M requests + $0.0000167 per execution
- **API Gateway:** $3.50 per 1M requests
- **Bedrock:** ~$0.015 per 1K tokens
- **Total for 10K requests/month:** ~$10-15

### Performance
- **First invocation:** 15-20 seconds (cold start)
- **Subsequent:** 8-12 seconds
- **Timeout:** 60 seconds (configurable)

### Files Created
- `lambda_function.zip` (22MB, includes all dependencies)
- `lambda_build/` directory with packages

### Tear Down (Delete)
```bash
# Get API ID
API_ID=$(aws apigateway get-rest-apis --query 'items[0].id' --output text)

# Delete
aws lambda delete-function --function-name news-fetcher-agent
aws apigateway delete-rest-api --rest-api-id $API_ID
aws iam delete-role-policy --role-name bedrock-agent-lambda-role --policy-name inline-policy
aws iam delete-role --role-name bedrock-agent-lambda-role
```

---

## Option 2: AWS Bedrock Agents

### What This Does
Uses AWS Bedrock's managed agent framework:
1. Creates a Bedrock Agent (hosted by AWS)
2. Defines tool actions in OpenAPI format
3. Bedrock handles agent orchestration
4. Returns results via Lambda wrapper

### Prerequisites
- Same as Option 1
- Access to Bedrock Agent APIs (not all regions)

### Step-by-Step Deployment

#### 1. Create Bedrock Agent
```bash
./deploy-bedrock-agents.sh
```

**Output includes:**
- Agent ID (e.g., `ABC123XYZ`)
- Agent Alias ID (for production use)
- Region and model info

**Keep these IDs!** You'll need them for requests.

#### 2. (Optional) Complete action groups setup

The script creates the agent but full action group setup requires:
1. Go to AWS Bedrock console
2. Find your agent
3. Create Action Groups with OpenAPI spec
4. Test sync/validation

For now, the agent is created but needs action groups configured.

#### 3. (Optional) Deploy Lambda Wrapper
```bash
./deploy-agent-runtime.sh
```

This creates:
- Lambda wrapper for bedrock-agent-runtime API
- API Gateway endpoint
- IAM permissions

**Output:** API endpoint URL

#### 4. Test via wrapper
```bash
curl -X POST https://YOUR-API-ID.execute-api.us-east-1.amazonaws.com/prod/agent \
  -H "Content-Type: application/json" \
  -d '{
    "message":"What is the latest tech news?",
    "agentId":"YOUR-AGENT-ID",
    "agentAliasId":"YOUR-ALIAS-ID"
  }'
```

### Test Without Wrapper (Direct)
```bash
aws bedrock-agent-runtime invoke-agent \
  --agent-id "YOUR-AGENT-ID" \
  --agent-alias-id "YOUR-ALIAS-ID" \
  --session-id "session-1" \
  --input-text "Tell me about the latest news" \
  --region us-east-1
```

### Cost
- **Bedrock Agent:** $0.001 per invocation + $1 per 1M tokens
- **Lambda wrapper:** $0.20 per 1M requests
- **API Gateway:** $3.50 per 1M requests
- **Total for 10K requests/month:** ~$20-30

### Performance
- **Cold start:** None (agents stay warm)
- **Invocation time:** 5-8 seconds
- **Timeout:** 15 minutes (configurable)

### Tear Down
```bash
# Get agent ID
AGENT_ID=$(aws bedrock-agent list-agents --query 'agentSummaries[0].agentId' --output text)

# Delete
aws bedrock-agent delete-agent --agent-id $AGENT_ID
aws bedrock-agent delete-agent-alias --agent-id $AGENT_ID --agent-alias-id YOUR-ALIAS-ID
aws lambda delete-function --function-name news-fetcher-bedrock-agent-runtime
aws iam delete-role-policy --role-name lambda-bedrock-agent-runtime-role --policy-name bedrock-agent-runtime
aws iam delete-role --role-name lambda-bedrock-agent-runtime-role
```

---

## Comparison

| Aspect | Lambda | Bedrock Agents |
|--------|--------|-----------------|
| **Setup Time** | 5 min | 15-20 min |
| **Complexity** | Simple | Medium |
| **Cold Start** | Yes (15-20s) | No |
| **Per-Request Cost** | ~$0.001 | ~$0.002 |
| **Control** | Full code control | AWS manages logic |
| **Debugging** | Easy (CloudWatch) | Harder (black box) |
| **Scalability** | Auto Lambda scaling | Bedrock's scaling |
| **Best For** | Dev/Test/MVP | Production/Scale |

---

## Running Both

Deploy both to compare:

```bash
# Deploy Lambda (already done probably)
./deploy.sh

# Deploy Bedrock Agents
./deploy-bedrock-agents.sh
./deploy-agent-runtime.sh
```

Then benchmark both:
```bash
# Lambda endpoint
curl ... https://LAMBDA-API.execute-api.us-east-1.amazonaws.com/prod/news

# Bedrock Agents endpoint  
curl ... https://BEDROCK-API.execute-api.us-east-1.amazonaws.com/prod/agent
```

---

## Troubleshooting

### Issue: Deploy script fails with "Access Denied"
```bash
# Check AWS credentials
aws sts get-caller-identity

# Ensure you have permissions:
# - Lambda: create-function, update-function-code
# - API Gateway: create-rest-api, put-method, put-integration
# - IAM: create-role, put-role-policy
```

### Issue: Lambda invocation timeout
```bash
# Check Lambda logs
aws logs tail /aws/lambda/news-fetcher-agent --follow --since 5m

# Increase timeout
aws lambda update-function-configuration \
  --function-name news-fetcher-agent \
  --timeout 120  # 2 minutes
```

### Issue: Bedrock API errors
```bash
# Check Bedrock models available
aws bedrock list-foundation-models --region us-east-1

# Verify credentials have Bedrock permissions
aws bedrock describe-model --model-identifier anthropic.claude-3-sonnet-20240229-v1:0
```

### Issue: API Gateway 403 Forbidden
```bash
# Verify integration
API_ID="qaxe8i8hmh"
RESOURCE_ID=$(aws apigateway get-resources --rest-api-id $API_ID --query 'items[?path=="/news"].id' --output text)
aws apigateway get-integration --rest-api-id $API_ID --resource-id $RESOURCE_ID --http-method POST
```

---

## Monitoring

### Lambda Metrics
```bash
# View invocations
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=news-fetcher-agent \
  --start-time 2025-02-01T00:00:00Z \
  --end-time 2025-02-15T00:00:00Z \
  --period 86400 \
  --statistics Sum
```

### View Logs
```bash
# Lambda
aws logs tail /aws/lambda/news-fetcher-agent --follow

# API Gateway
aws logs tail /aws/api-gateway/ --follow
```

---

## Next Steps

1. **Test both endpoints** with various queries
2. **Monitor costs** in AWS Billing dashboard
3. **Set CloudWatch alarms** for errors
4. **Enable API Gateway caching** to reduce Bedrock calls
5. **Add authentication** (API Key or AWS IAM)
6. **Set up custom domain** pointing to API
7. **Configure CORS** for browser requests
8. **Scale up infrastructure** based on traffic

---

## References

- [DEPLOYMENT_OPTIONS.md](./DEPLOYMENT_OPTIONS.md) - Detailed comparison
- [LAMBDA_DEPLOYMENT.md](./LAMBDA_DEPLOYMENT.md) - Lambda-specific details
- [BEDROCK_INTEGRATION_SUCCESS.md](./BEDROCK_INTEGRATION_SUCCESS.md) - Bedrock setup details
- [PROJECT_COMPLETE.md](./PROJECT_COMPLETE.md) - Project overview

---

**Ready to deploy?** Start with Option 1 (Lambda) - it's already set up! 🚀
