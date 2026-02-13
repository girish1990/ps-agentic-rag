# Quick Start Commands

## ⚡ 30-Second Setup

### Local Testing
```bash
# 1. Install dependencies
pip install -r requirements.txt

# 2. Run agent
python agent.py "Get me the latest tech news"
```

### Podman on M1 Mac
```bash
# 1. Start Podman VM (if not running)
podman machine start

# 2. Run with Compose
podman-compose up --build

# 3. Test in another terminal
curl http://localhost:8000/health
```

### AWS Deployment
```bash
# 1. Deploy
chmod +x deploy.sh
./deploy.sh

# 2. Test (use API URL from output)
curl -X POST https://YOUR_API_ID.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest news"}'
```

---

## 🔧 Common Commands

### Development

```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Run tests
python -m pytest tests/

# Run with custom message
python agent.py "What is trending in AI?"

# Run with debug logging
DEBUG=1 python agent.py "Get tech news"

# Start FastAPI server
python -m uvicorn api_server:app --reload --port 8000

# Test API endpoint
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me business news"}'
```

### Docker/Podman

```bash
# Build image
docker build -t news-agent:latest .

# Run container
docker run -p 8000:8000 \
  -v ~/.aws:/root/.aws:ro \
  news-agent:latest

# Run with Compose
docker-compose up

# View logs
docker-compose logs -f news-agent

# Stop services
docker-compose down

# Remove images
docker-compose down --rmi all

# On M1 Mac with Podman
podman-compose up --build
podman-compose logs -f
```

### AWS

```bash
# Check credentials
cat ~/.aws/credentials

# List available Bedrock models
aws bedrock list-foundation-models --region us-east-1

# Deploy to AWS
chmod +x deploy.sh
./deploy.sh

# View Lambda function
aws lambda get-function --function-name news-fetcher-agent

# View Lambda logs
aws logs tail /aws/lambda/news-fetcher-agent --follow

# Invoke Lambda directly
aws lambda invoke \
  --function-name news-fetcher-agent \
  --payload '{"message":"Get latest news"}' \
  response.json
cat response.json

# List API Gateways
aws apigateway get-rest-apis

# Delete resources
aws lambda delete-function --function-name news-fetcher-agent
aws iam delete-role --role-name NewsAgentLambdaExecutionRole
aws apigateway delete-rest-api --rest-api-id [API_ID]
```

### Testing

```bash
# Test single function
python -c "from agent_tool import fetch_google_news; import json; print(json.dumps(fetch_google_news('AI'), indent=2))"

# Test Hacker News
python -c "from agent_tool import fetch_hackernews_top; import json; print(json.dumps(fetch_hackernews_top(5), indent=2))"

# Test agent
python agent.py "Get me trending technology news"

# Test API health
curl http://localhost:8000/health

# Test API with JSON
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{
    "message": "What are the top tech stories?",
    "max_iterations": 10
  }' | jq .
```

---

## 📋 Typical Workflows

### Workflow 1: Local Development
```bash
# 1. Setup
git clone <repo>
cd agentcore-news-fetcher
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# 2. Test
python agent.py "Get me the latest news"

# 3. Start API server
python -m uvicorn api_server:app --reload

# 4. Test in another terminal
curl http://localhost:8000/health
curl -X POST http://localhost:8000/news -H "Content-Type: application/json" -d '{"message":"Tech news"}'
```

### Workflow 2: Podman Testing (M1 Mac)
```bash
# 1. Ensure Podman is running
podman machine start

# 2. Build and run
podman-compose up --build

# 3. Test
curl http://localhost:8000/health

# 4. Stop
podman-compose down
```

### Workflow 3: AWS Deployment
```bash
# 1. Verify AWS credentials
aws sts get-caller-identity

# 2. Deploy
chmod +x deploy.sh
./deploy.sh

# 3. Note the API endpoint

# 4. Test deployment
curl -X POST https://{API_ID}.execute-api.us-east-1.amazonaws.com/prod/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get latest news"}'

# 5. Monitor
aws logs tail /aws/lambda/news-fetcher-agent --follow
```

### Workflow 4: Add New News Source
```bash
# 1. Edit agent_tool.py
# 2. Add new function
# 3. Register in TOOLS list
# 4. Add handler in process_tool_call()
# 5. Test locally first
# 6. Deploy when ready
```

---

## 🐛 Quick Troubleshooting

### "ModuleNotFoundError: No module named 'boto3'"
```bash
pip install -r requirements.txt
```

### "ValidationException: Could not invoke model"
```bash
# Check region
export AWS_REGION=us-east-1
aws bedrock list-foundation-models --region us-east-1
```

### "Access Denied" from Bedrock
```bash
# Verify credentials
aws sts get-caller-identity

# Check role
aws iam get-role --role-name NewsAgentLambdaExecutionRole
```

### "ConnectionError" fetching news
```bash
# Check internet
curl https://news.google.com

# Increase timeout in agent_tool.py
response = requests.get(url, timeout=30)
```

### Podman not found on M1 Mac
```bash
# Install Podman
brew install podman

# Start machine
podman machine start

# Verify
podman ps
```

---

## 📊 Performance Commands

```bash
# Time the agent
time python agent.py "Get tech news"

# Profile memory usage
python -m memory_profiler agent.py "Get tech news"

# Check dependencies size
du -sh venv/lib/python*/site-packages/

# List installed packages
pip list
```

---

## 🚀 Advanced

### Run with Custom Model
```bash
export MODEL_ID=anthropic.claude-3-opus-20240229
python agent.py "Get tech news"
```

### Run with Custom AWS Profile
```bash
export AWS_PROFILE=production
python agent.py "Get tech news"
```

### Debug Mode
```bash
export LOG_LEVEL=DEBUG
python agent.py "Get tech news"
```

### Batch Processing
```bash
for query in "tech news" "business news" "AI trends"; do
  echo "Query: $query"
  python agent.py "$query"
  echo "---"
done
```

### Load Test with wrk
```bash
# Install wrk
brew install wrk

# Load test (restart API server first)
wrk -t4 -c100 -d30s \
  -s load_test.lua \
  http://localhost:8000/news
```

---

## 📚 Documentation Files

```bash
# Master documentation
cat README.md

# Quick start guide
cat START_HERE.md

# This file
cat QUICKSTART.md

# File index
ls -la
```

---

## 🔗 Useful Links

- AWS Bedrock: https://docs.aws.amazon.com/bedrock/
- Claude API: https://docs.anthropic.com/
- FastAPI: https://fastapi.tiangolo.com/
- Podman: https://podman.io/
- Tool Use: https://docs.anthropic.com/en/docs/build-a-system-prompt-for-claude

---

**Pro Tips:**
- Use `jq` for pretty JSON: `curl ... | jq .`
- Use `watch` for monitoring: `watch "aws logs tail ..."`
- Use `tmux` for multiple terminals
- Save API endpoint to environment: `export API_URL="..."`

---

Last updated: February 2026
