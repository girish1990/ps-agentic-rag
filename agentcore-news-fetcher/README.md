# AgentCore News Fetcher Agent

## Overview

AgentCore News Fetcher is a production-ready AWS Bedrock agent that autonomously fetches, aggregates, and analyzes news from multiple sources. It demonstrates enterprise-grade AI agent patterns using Claude 3.5 Sonnet with tool use capabilities.

**Key Features:**
- 🤖 Autonomous agent with tool-use decision making
- 📰 Multi-source news aggregation (Google News, Hacker News, RSS)
- ☁️ AWS Lambda deployment ready
- 🐳 Podman/Docker support (M1 Mac compatible)
- 🚀 FastAPI REST endpoints
- 📊 Bedrock integration with streaming support
- 🔧 Extensible tool architecture

---

## Architecture

### System Flow

```
User Request
    ↓
[FastAPI/Lambda Entry]
    ↓
[NewsAgent with Bedrock]
    ├─→ Send message to Claude 3.5 Sonnet
    ├─→ Claude decides which tool to use
    ├─→ [Execute Tool]
    │   ├─ fetch_google_news
    │   ├─ fetch_hackernews_top
    │   ├─ get_news_by_category
    │   └─ fetch_news_from_rss
    ├─→ Return tool results
    ├─→ Claude synthesizes response
    └─→ Return final response
    ↓
Output (REST API / Lambda)
```

### Components

| Component | Purpose | Technology |
|-----------|---------|-----------|
| **Agent** | Decision maker & orchestrator | AWS Bedrock + Claude 3.5 |
| **Tools** | Data sources & actions | Python + Requests |
| **API** | REST interface | FastAPI + Uvicorn |
| **Runtime** | Execution environment | Python 3.11 + Lambda/Docker |
| **Deployment** | Cloud infrastructure | AWS Lambda + API Gateway |

---

## Prerequisites

### Local Development
- Python 3.11+
- pip/Poetry
- AWS credentials (`~/.aws/credentials`)
- Internet connection

### Podman (M1 Mac)
- Podman 4.0+
- Podman Machine running
- 2GB+ RAM allocated

### AWS Deployment
- AWS Account with Bedrock access
- AWS CLI v2.0+
- IAM permissions:
  - `bedrock:InvokeModel`
  - `lambda:CreateFunction`
  - `apigateway:*`
  - `iam:CreateRole`
  - `logs:*`

---

## Installation

### Option 1: Local Python (Fastest)

```bash
# Navigate to project
cd agentcore-news-fetcher

# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Test
python agent.py "Get me the latest news"
```

### Option 2: Docker/Podman

```bash
# Build image (M1 Mac optimized)
docker build -t news-agent:latest .

# Or with Podman
podman build -t news-agent:latest .

# Run container
docker run -p 8000:8000 \
  -v ~/.aws:/root/.aws:ro \
  -e AWS_REGION=us-east-1 \
  news-agent:latest

# Test API
curl http://localhost:8000/health
```

### Option 3: Docker Compose (Recommended for M1)

```bash
# Start services
podman-compose up --build

# View logs
podman-compose logs -f

# Stop services
podman-compose down
```

---

## Usage

### 1. Command Line

```bash
# Basic usage
python agent.py "Get me the latest technology news"

# Multiple words
python agent.py Get me trending business news and summarize key points

# Custom queries
python agent.py "What's happening in AI and machine learning today?"
```

### 2. FastAPI Server

```bash
# Start server
python -m uvicorn api_server:app --reload

# Health check
curl http://localhost:8000/health

# Fetch news
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{
    "message": "Get me the latest tech news",
    "max_iterations": 10
  }'

# View API docs
# Visit: http://localhost:8000/docs
```

### 3. AWS Lambda

```bash
# Deploy
chmod +x deploy.sh
./deploy.sh

# Test endpoint
export API_URL="https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod"

curl -X POST "$API_URL/news" \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest news"}'
```

---

## Configuration

### Environment Variables

```bash
# AWS Configuration
export AWS_REGION=us-east-1
export AWS_PROFILE=default

# Model Configuration
export MODEL_ID=anthropic.claude-3-5-sonnet-20241022

# Server Configuration
export PORT=8000
export HOST=0.0.0.0

# Logging
export LOG_LEVEL=INFO
export LOG_FORMAT=json  # or 'text'

# Agent Configuration
export MAX_ITERATIONS=10
export TEMPERATURE=0.7
export MAX_TOKENS=4096
```

### Model Options

- `anthropic.claude-3-5-sonnet-20241022` (Recommended - best speed/quality)
- `anthropic.claude-3-opus-20240229` (Most capable but slower)
- `anthropic.claude-3-haiku-20240307` (Fastest/cheapest)

---

## API Endpoints

### POST /news
Fetch news based on user request

**Request:**
```json
{
  "message": "Get me the latest technology news",
  "max_iterations": 10
}
```

**Response:**
```json
{
  "status": "success",
  "response": "Here are the latest tech news stories...",
  "iterations": 3
}
```

### GET /health
Health check endpoint

**Response:**
```json
{
  "status": "healthy",
  "service": "News Fetcher Agent",
  "version": "1.0.0"
}
```

### POST /chat
Chat interface (alias for /news)

### GET /
API information and documentation

### GET /docs
Interactive API documentation (Swagger UI)

---

## Tools Reference

### fetch_google_news
Fetches latest news from Google News RSS feed

**Parameters:**
- `query` (required): Search topic or query
- `max_items` (optional): Number of articles (default: 10)

**Example:**
```python
{
  "query": "artificial intelligence",
  "max_items": 5
}
```

### fetch_hackernews_top
Gets top stories from Hacker News

**Parameters:**
- `max_items` (optional): Number of stories (default: 5)

**Example:**
```python
{
  "max_items": 10
}
```

### get_news_by_category
Fetches news by category from multiple sources

**Parameters:**
- `category` (required): news category
- `max_items` (optional): items per source (default: 5)

**Categories:**
- `tech` - Technology news
- `business` - Business news
- `general` - General news
- `health` - Health news
- `science` - Science news

**Example:**
```python
{
  "category": "tech",
  "max_items": 5
}
```

### fetch_news_from_rss
Fetches from custom RSS feed

**Parameters:**
- `feed_url` (required): RSS feed URL
- `max_items` (optional): Number of items (default: 5)

**Example:**
```python
{
  "feed_url": "http://feeds.bbc.co.uk/news/rss.xml",
  "max_items": 10
}
```

---

## Extending the Project

### Adding New Tools

1. **Define tool function** in `agent_tool.py`:
```python
def fetch_custom_source(query: str) -> dict:
    """Fetch from custom news source"""
    try:
        # Your implementation
        return {
            "status": "success",
            "articles": [...],
        }
    except Exception as e:
        return {"status": "error", "error": str(e)}
```

2. **Register in TOOLS list**:
```python
TOOLS = [
    {
        "name": "fetch_custom_source",
        "description": "Fetches news from custom source",
        "input_schema": {
            "type": "object",
            "properties": {
                "query": {"type": "string"},
            },
            "required": ["query"],
        },
    },
    # ... existing tools
]
```

3. **Add handler in process_tool_call()**:
```python
elif tool_name == "fetch_custom_source":
    return fetch_custom_source(query=tool_input.get("query", ""))
```

### Adding Database Support

```python
# In agent.py
import boto3

dynamodb = boto3.resource('dynamodb')
table = dynamodb.Table('news_cache')

# Cache articles
table.put_item(Item={
    'article_id': article['link'],
    'timestamp': datetime.now().isoformat(),
    'content': article,
})
```

### Adding Authentication

```python
# In api_server.py
from fastapi.security import HTTPBearer

security = HTTPBearer()

@app.post("/news")
async def fetch_news(request: NewsRequest, credentials = Depends(security)):
    # Validate credentials
    pass
```

---

## Deployment Guides

### AWS Lambda Deployment (Automatic)

```bash
chmod +x deploy.sh
./deploy.sh
```

This creates:
- Lambda function with Bedrock permissions
- IAM execution role
- API Gateway with /news endpoint
- CloudWatch logs

### Manual AWS Deployment

```bash
# 1. Create ZIP package
cd agentcore-news-fetcher
pip install -r requirements.txt -t package/
cp agent.py agent_tool.py package/
cd package && zip -r ../lambda.zip . && cd ..

# 2. Create IAM role
aws iam create-role \
  --role-name NewsAgentRole \
  --assume-role-policy-document file://trust-policy.json

# 3. Create Lambda function
aws lambda create-function \
  --function-name news-agent \
  --runtime python3.11 \
  --role arn:aws:iam::ACCOUNT:role/NewsAgentRole \
  --handler agent.lambda_handler \
  --zip-file fileb://lambda.zip \
  --timeout 60

# 4. Create API Gateway
# See deploy.sh for details
```

### Terraform Deployment (Coming Soon)

```bash
cd terraform/
terraform init
terraform plan
terraform apply
```

### ECS/EKS Deployment

```bash
# Build image
docker build -t news-agent:1.0 .

# Push to ECR
aws ecr get-login-password | docker login --username AWS --password-stdin YOUR_ECR_URI
docker tag news-agent:1.0 YOUR_ECR_URI/news-agent:1.0
docker push YOUR_ECR_URI/news-agent:1.0

# Deploy to ECS/EKS
# See infrastructure files
```

---

## Monitoring & Debugging

### CloudWatch Logs

```bash
# View Lambda logs
aws logs tail /aws/lambda/news-fetcher-agent --follow

# Search for errors
aws logs filter-log-events \
  --log-group-name /aws/lambda/news-fetcher-agent \
  --filter-pattern "ERROR"
```

### Local Debugging

```bash
# Enable verbose logging
export LOG_LEVEL=DEBUG
python agent.py "your query"

# Print tool calls
# Agent automatically logs all tool calls to stdout
```

### Testing Individual Tools

```python
from agent_tool import fetch_google_news, fetch_hackernews_top

# Test Google News
result = fetch_google_news("AI", max_items=5)
print(result)

# Test Hacker News
result = fetch_hackernews_top(max_items=10)
print(result)
```

---

## Performance Tuning

### Optimize Token Usage
- Reduce system prompt size
- Limit tool descriptions
- Set appropriate max_tokens

### Improve Speed
- Use Haiku model for fast responses
- Reduce max_iterations
- Cache tool results

### Reduce Costs
- Use Haiku for simple queries
- Cache API responses
- Batch requests

**Example Cost Estimates:**
| Model | Input (1M tokens) | Output (1M tokens) |
|-------|-------------------|-------------------|
| Haiku | $0.80 | $4.00 |
| Sonnet | $3.00 | $15.00 |
| Opus | $15.00 | $75.00 |

---

## Troubleshooting

### Authentication Issues

**Problem:** "InvalidParameterException: Access Denied"

**Solution:**
```bash
# Check credentials
cat ~/.aws/credentials

# Verify IAM policy
aws iam get-role-policy --role-name NewsAgentRole --policy-name BedrockAccess

# Check Bedrock access
aws bedrock list-foundation-models --region us-east-1
```

### Model Not Available

**Problem:** "ValidationException: Could not invoke model"

**Solution:**
- Verify model ID matches available models
- Check region supports the model
- Confirm Bedrock access is enabled

### Network Timeouts

**Problem:** "ReadTimeoutError" fetching news

**Solution:**
```python
# Increase timeout in agent_tool.py
response = requests.get(url, timeout=30)  # Increase from 10 to 30
```

### Lambda Package Size

**Problem:** "An error occurred (RequestEntityTooLargeException)"

**Solution:**
```bash
# Use Lambda Layers for dependencies
aws lambda publish-layer-version \
  --layer-name news-dependencies \
  --zip-file fileb://layer.zip
```

---

## Project Roadmap

- [x] Basic news fetching from multiple sources
- [x] Bedrock integration
- [x] AWS Lambda deployment
- [x] FastAPI REST server
- [ ] Terraform IaC templates
- [ ] Vector database integration (Pinecone/Weaviate)
- [ ] Semantic search capabilities
- [ ] Web UI dashboard
- [ ] Email/Slack notifications
- [ ] Chat history persistence
- [ ] Fine-tuned models
- [ ] Real-time streaming responses

---

## Contributing

Contributions welcome! Areas to extend:
- Additional news sources
- Better article summarization
- Category classification
- Fact-checking integration
- Multi-language support

---

## License

MIT License - See LICENSE file

---

## Resources

- [AWS Bedrock Documentation](https://docs.aws.amazon.com/bedrock/)
- [Claude API Documentation](https://docs.anthropic.com/)
- [Tool Use Guide](https://docs.anthropic.com/en/docs/build-a-system-prompt-for-claude)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [AWS Lambda Guide](https://docs.aws.amazon.com/lambda/)

---

## Support

For issues, questions, or contributions:
1. Check START_HERE.md for quick start
2. Review troubleshooting section above
3. Check AWS CloudWatch logs
4. Verify AWS credentials and permissions

---

**Last Updated:** February 2026 | **Version:** 1.0.0
