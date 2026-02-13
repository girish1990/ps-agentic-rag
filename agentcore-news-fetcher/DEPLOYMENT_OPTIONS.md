# AWS Deployment Options

This project supports **TWO** deployment approaches to AWS. Choose based on your needs.

---

## Option 1: AWS Lambda + API Gateway (Current ✅)

**Status:** Production ready and tested  
**Endpoint:** https://qaxe8i8hmh.execute-api.us-east-1.amazonaws.com/prod/news

### How it works
```
Client → API Gateway → Lambda → Bedrock Claude → News Tools → Response
```

### Pros ✅
- **Simple setup** - Single Lambda function + one API Gateway endpoint
- **Fast invocation** - Direct Lambda invocation, minimal overhead
- **Proven working** - Already deployed and tested
- **Cost effective** - Pay per invocation (low volume = low cost)
- **Full control** - All logic in your code (agent.py)
- **Agile** - Easy to modify agent behavior

### Cons ❌
- **Cold starts** - ~15-20 seconds on first invocation
- **Manual tool routing** - You code the tool dispatcher (already done)
- **Less abstraction** - Need to handle all agent logic yourself

### Deployment
```bash
./deploy.sh
```

### Testing
```bash
curl -X POST https://qaxe8i8hmh.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"latest tech news"}'
```

### Cost (Monthly)
- Lambda: ~$0.001 per invocation
- API Gateway: ~$3.50 per 1M requests
- Bedrock: ~$0.015 per 1K tokens
- **Estimated:** $10-50/month for 10K-100K requests

### When to use
- You want fast, simple deployment
- You have existing business logic to integrate
- You prefer maximum control
- Cold starts are acceptable
- Low to medium traffic (<100K requests/month)

---

## Option 2: AWS Bedrock Agents (Managed)

**Status:** Available with two sub-options  
**Complexity:** Medium-High (requires Bedrock Agent setup)

### How it works
```
Client → API Gateway → Lambda Wrapper → Bedrock Agent Runtime → News Tools → Response
```

### Architecture
1. **Bedrock Agent** - Managed agent hosted in Bedrock (handles orchestration)
2. **Action Groups** - Tool definitions in OpenAPI format
3. **Agent Alias** - Stable endpoint for invocation
4. **Lambda Wrapper** - Thin adapter for HTTP interface

### Pros ✅
- **Managed orchestration** - Bedrock handles agent logic
- **Hot agents** - No cold start delays (agent stays warm)
- **Built-in features** - Memory management, tool routing, streaming
- **Multi-step workflows** - Agent can chain tool calls automatically
- **Production ready** - AWS-managed reliability

### Cons ❌
- **More complex setup** - Action groups, OpenAPI specs
- **Requires AWS Console** - Full setup needs Bedrock Agent console
- **Higher latency** - Extra hop through Bedrock Agent service
- **More expensive** - Agent hosting + invocations
- **Less transparent** - Less visibility into agent decisions

### Deployment
```bash
# Step 1: Create Bedrock Agent
./deploy-bedrock-agents.sh

# Step 2: Set up Lambda wrapper with Agent Runtime
./deploy-agent-runtime.sh
```

### Cost (Monthly)
- Bedrock Agent: $0.001 per invocation + $1 per 1M tokens
- Lambda wrapper: ~$0.001 per invocation
- API Gateway: ~$3.50 per 1M requests
- **Estimated:** $20-100/month for 10K-100K requests (higher than Lambda)

### When to use
- You want AWS to manage agent logic
- You need hot agents (no cold starts)
- Complex multi-step workflows
- Medium to high traffic (>100K requests/month)
- You prefer less code management

---

## Detailed Comparison

| Feature | Lambda + API Gateway | Bedrock Agents |
|---------|----------------------|-----------------|
| **Setup Time** | 5 minutes | 15-20 minutes |
| **Complexity** | Simple | Medium |
| **Cold Start** | 15-20s | None (hot) |
| **Invocation Time** | 8-12s | 5-8s |
| **Code Control** | Full | Limited (Bedrock) |
| **Tool Routing** | Manual (you code) | Automatic (Bedrock) |
| **Learning Curve** | Low | Medium |
| **Maintenance** | Code updates | Agent config updates |
| **Scalability** | Auto (Lambda) | Managed (Bedrock) |
| **Cost (1M reqs/mo)** | ~$50 | ~$100 |
| **Best For** | MVP/Testing | Production/High-volume |

---

## Quick Start Paths

### Path A: Get Started NOW (Recommended)
```bash
# Using existing Lambda deployment
curl -X POST https://qaxe8i8hmh.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"latest news"}'
```

### Path B: Deploy Fresh Lambda
```bash
# Remove old deployment
aws lambda delete-function --function-name news-fetcher-agent
aws apigateway delete-rest-api --rest-api-id qaxe8i8hmh

# Deploy new
./deploy.sh
```

### Path C: Try Bedrock Agents
```bash
# Create the agent
./deploy-bedrock-agents.sh
# Follow instructions to set up action groups in AWS Console
# Or deploy wrapper
./deploy-agent-runtime.sh
```

---

## Hybrid Approach (Advanced)

Run **BOTH** deployments and switch based on workload:

```bash
# Deploy both
./deploy.sh                     # Lambda for quick/low latency
./deploy-agent-runtime.sh       # Bedrock Agents for complex workflows
```

Then route requests:
- Simple queries → Lambda API
- Complex queries → Bedrock Agent API
- Test API differences → Use both

---

## Troubleshooting

### Lambda Deployment Issues
```bash
# Check Lambda logs
aws logs tail /aws/lambda/news-fetcher-agent --follow

# Check API Gateway
aws apigateway get-rest-apis

# Invoke Lambda directly
aws lambda invoke --function-name news-fetcher-agent \
  --payload '{"message":"test"}' response.json
```

### Bedrock Agent Issues
```bash
# List agents
aws bedrock-agent list-agents

# Test agent directly
aws bedrock-agent-runtime invoke-agent \
  --agent-id "YOUR-ID" \
  --agent-alias-id "YOUR-ALIAS" \
  --input-text "What is news?"
```

---

## Migration Path

If you start with Lambda and need Bedrock Agents later:

1. Keep Lambda running (no downtime)
2. Deploy Bedrock Agents alongside
3. Update client to use both endpoints
4. Gradually migrate traffic to Bedrock Agents
5. Once stable, disable Lambda

---

## Support & Documentation

- **Lambda Deployment:** See [LAMBDA_DEPLOYMENT.md](./LAMBDA_DEPLOYMENT.md)
- **Bedrock Integration:** See [BEDROCK_INTEGRATION_SUCCESS.md](./BEDROCK_INTEGRATION_SUCCESS.md)
- **Project Overview:** See [PROJECT_COMPLETE.md](./PROJECT_COMPLETE.md)

---

## Recommendation

**For most use cases:** Start with **Option 1 (Lambda)**
- It's already working
- Simple to understand and modify
- Easy to debug
- Perfect for testing and learning
- Low cost for development

**For production:** Consider **Option 2 (Bedrock Agents)** later
- Easier to scale
- AWS manages reliability
- Better for complex workflows
- Worth the extra cost at scale

**Best approach:** Deploy both and benchmark which works better for your traffic patterns.
