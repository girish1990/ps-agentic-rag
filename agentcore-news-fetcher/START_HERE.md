# 🚀 START HERE - News Fetcher Agent

Welcome to the **AgentCore News Fetcher** - an AWS Bedrock-powered news aggregation agent!

## What is this?

This is a **sample project** demonstrating AWS Bedrock integration with tool-use capabilities. The agent can:
- ✅ Fetch latest news from Google News
- ✅ Get trending stories from Hacker News
- ✅ Support custom RSS feeds
- ✅ Organize news by category
- ✅ Deploy to AWS Lambda/API Gateway
- ✅ Run locally with Podman (M1 Mac compatible)

## Quick Start

### 1️⃣ **Local Testing** (5 minutes)

#### Prerequisites
- Python 3.11+
- AWS credentials configured (`~/.aws/credentials`)
- m1 Mac + Podman (optional)

#### Option A: Direct Python
```bash
# Install dependencies
pip install -r requirements.txt

# Run the agent
python agent.py "Get me the latest technology news"
```

#### Option B: Podman (M1 Mac)
```bash
# Build and run
podman-compose up --build

# In another terminal, test the API
curl http://localhost:8000/health
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest tech news"}'
```

---

### 2️⃣ **Deploy to AWS** (10 minutes)

#### Prerequisites
- AWS account with Bedrock access
- AWS CLI configured
- IAM permissions for Lambda, API Gateway, IAM

#### One-Command Deployment
```bash
# Make the deploy script executable
chmod +x deploy.sh

# Deploy to AWS
./deploy.sh
```

The script will:
- ✅ Create IAM role with Bedrock permissions
- ✅ Package and upload Lambda function
- ✅ Create API Gateway
- ✅ Output API endpoint URL

#### Test the AWS Deployment
```bash
# Get the API endpoint from deploy script output
curl -X POST https://{API_ID}.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me trending tech news"}'
```

---

## Project Structure

```
agentcore-news-fetcher/
├── agent.py              # Main Bedrock agent with tool use
├── agent_tool.py         # News fetching tools
├── api_server.py         # FastAPI REST server
├── requirements.txt      # Python dependencies
├── Dockerfile            # Container image (M1 Mac optimized)
├── docker-compose.yaml   # Local Podman setup
├── deploy.sh             # AWS Lambda deployment
├── terraform/            # IaC for AWS (coming)
└── README.md             # Full documentation
```

---

## Key Concepts

### 🤖 Agent Pattern
- Uses AWS Bedrock Claude model
- Implements tool-use for autonomous action
- Iterative decision-making loop
- No authentication required for news sources

### 🛠️ Available Tools
1. **fetch_google_news** - Search Google News by topic
2. **fetch_hackernews_top** - Get top Hacker News stories
3. **get_news_by_category** - Category-based aggregation
4. **fetch_news_from_rss** - Custom RSS feed support

### 🏗️ Deployment Options
| Option | Setup Time | Cost | Use Case |
|--------|-----------|------|----------|
| Local Python | 2 min | $0 | Development |
| Podman M1 Mac | 5 min | $0 | Testing |
| AWS Lambda | 10 min | $0.20/million invocations | Production |

---

## Extending This Project

### Add New News Sources
Edit `agent_tool.py` and add:
```python
def fetch_custom_news(source_url: str) -> dict:
    # Your custom fetching logic
    pass
```

### Add More Tools
Define in `TOOLS` list and implement in `process_tool_call()`

### Change the Model
```python
agent = NewsAgent(model_id="anthropic.claude-3-opus-20240229")
```

### Add Database/Caching
- Integrate DynamoDB for caching articles
- Add RDS for historical data
- Use ElastiCache for Redis caching

---

## Environment Variables

```bash
# AWS Region (default: us-east-1)
export AWS_REGION=us-east-1

# Bedrock Model ID
export MODEL_ID=anthropic.claude-3-5-sonnet-20241022

# Server Port
export PORT=8000

# Log Level
export LOG_LEVEL=INFO
```

---

## Troubleshooting

### ❌ "Invalid API Key/Credentials"
- Check: `cat ~/.aws/credentials`
- Role should have `bedrock:InvokeModel` permission

### ❌ "Model not found"
- Verify Bedrock is available in your region
- Check model ID matches your AWS account access

### ❌ "Podman command not found"
- Install: `brew install podman`
- Start VM: `podman machine start`

### ❌ "Tool use not working"
- Check CloudWatch logs: `aws logs tail /aws/lambda/news-fetcher-agent`
- Verify tools are in system prompt

---

## Next Steps

1. **Test Locally** - Run the agent with sample prompts
2. **Deploy to AWS** - Execute deploy.sh
3. **Extend Tools** - Add your own data sources
4. **Add Storage** - Integrate database for history
5. **Build Dashboard** - Create UI for the agent

---

## Support & Resources

- AWS Bedrock Docs: https://docs.aws.amazon.com/bedrock/
- Claude API: https://docs.anthropic.com/
- Tool Use Guide: https://docs.anthropic.com/en/docs/build-a-system-prompt-for-claude
- Original Setup: See SETUP_GUIDE.md

---

**Ready to test? Start with:**
```bash
python agent.py "What's trending in technology?"
```

Questions? Check README.md for detailed documentation.
