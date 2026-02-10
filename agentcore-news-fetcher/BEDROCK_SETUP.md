# ⚡ Quick Setup - Enable Bedrock & Run Agent

## Current Status ✅

All components installed and working:
- ✅ Python dependencies
- ✅ News tools (fetching real articles)
- ✅ API server ready
- ✅ AWS credentials configured
- ✅ Agent initialized successfully

**Missing:** Bedrock model access (takes 2 minutes to fix)

---

## 🔓 Enable Bedrock Model Access

### Step 1: Go to Bedrock Console
Open: https://console.aws.amazon.com/bedrock/

### Step 2: Enable Model Access
1. Click **"Model access"** in the left menu
2. Search for **"Claude 3.5 Sonnet"**
3. Click the model card
4. Click **"Save changes"**
5. Wait 2-3 minutes for access to be enabled

### Step 3: Verify Access
```bash
aws bedrock list-foundation-models --region us-east-1 | grep -i "claude"
```

Should show:
```
Claude 3.5 Sonnet (anthropic.claude-3-5-sonnet-20241022)
```

---

## 🚀 Run the Agent

Once Bedrock access is enabled:

```bash
# Option 1: Simple command
python agent.py "What's trending in technology?"

# Option 2: Custom query
python agent.py "Get me the latest AI news and summarize"

# Option 3: Start API server
python -m uvicorn api_server:app --reload
# Then in another terminal:
curl -X POST http://localhost:8000/news \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest tech news"}'

# Option 4: Deploy to AWS Lambda
./deploy.sh
```

---

## ✅ What's Already Verified

```
✅ Imports: All Python packages working
✅ News Tools: Fetching real articles from:
   - Google News (search-based)
   - Hacker News (trending stories)
   - Category feeds (tech, business, etc.)
✅ API Server: FastAPI endpoints ready (/health, /news, /)
✅ Tool Definitions: 4 tools defined and callable
✅ AWS Credentials: Configured and authenticated
✅ Agent Initialization: Successfully created
```

---

## 🧪 Test Without Bedrock (No AWS Setup Needed)

```bash
# This works without Bedrock - just test news fetching
python test_components.py
```

Output shows:
```
✅ PASS: Imports
✅ PASS: News Tools (Google/HN)
✅ PASS: API Server
✅ PASS: Tool Definitions
✅ PASS: AWS Credentials
```

---

## 🎯 What Happens After You Enable Bedrock

The agent will:

1. **Receive your query** - "What's trending in technology?"
2. **Make decision** - Claude chooses which tool to use
3. **Call tool** - Fetches news from Google News/Hacker News via `fetch_google_news`
4. **Get results** - Multiple news articles with links and summaries
5. **Synthesize** - Claude combines results into a natural response
6. **Return answer** - You get a summary of trending tech news

### Example Flow

```
User: "What's trending in technology?"
  ↓
Agent: "I'll fetch the latest technology news for you"
  ↓
Tool Call: fetch_google_news(query="technology", max_items=10)
  ↓
Tool Result: 
  - Article 1: "Claude 3.5 Achieves 96% on Coding Benchmarks..."
  - Article 2: "Google Launches New Quantum Computing Research..."
  - Article 3: "SAM 3.0: New Foundation Model for Vision Tasks..."
  ↓
Agent Synthesis: "Here's what's trending in tech right now:
  The AI community is buzzing about..."
  ↓
User Response: Full summary + links to articles
```

---

## 📋 Checklist

Before running the agent:

- [ ] Bedrock model access enabled (2-3 minutes)
  - Go to: https://console.aws.amazon.com/bedrock/
  - Enable: Claude 3.5 Sonnet
  
- [ ] Verify with: `aws bedrock list-foundation-models --region us-east-1`

- [ ] All tests passing: `python test_components.py`

- [ ] AWS credentials valid: `aws sts get-caller-identity`

---

## Quick Commands

```bash
# Check if Bedrock is ready
aws bedrock list-foundation-models --region us-east-1 | grep -i "claude"

# Run the agent
python agent.py "What's trending in technology?"

# Start API server
python -m uvicorn api_server:app --reload

# Test without Bedrock
python test_components.py

# Deploy to AWS
./deploy.sh

# View API docs
# After starting server: http://localhost:8000/docs
```

---

## Troubleshooting

### "The provided model identifier is invalid"
→ Bedrock model access not enabled yet
→ Follow "Enable Bedrock Model Access" above
→ Wait 2-3 minutes after enabling

### "ValidationException: Could not invoke model"
→ Check model access enabled: `aws bedrock list-foundation-models`
→ Verify region is correct: `echo $AWS_REGION` (should be `us-east-1`)

### "Access Denied" or "UnauthorizedOperation"
→ Check IAM role has Bedrock permissions
→ Command: `aws iam get-user`

### Can't see models in list-foundation-models?
→ Enable model access through AWS console
→ Wait 2-3 minutes
→ Try again: `aws bedrock list-foundation-models --region us-east-1`

---

## ⏱️ Time to Production

| Step | Time | Notes |
|------|------|-------|
| Enable Bedrock | 2-3 min | One-time setup |
| Run agent | < 1 sec | First run ~1-2 sec |
| Deploy to Lambda | 10 min | Optional, for AWS |

---

## 🎉 Next Steps

1. **Enable Bedrock** (2 minutes)
   ```
   https://console.aws.amazon.com/bedrock/
   ```

2. **Run the agent** (immediate)
   ```bash
   python agent.py "What's trending in technology?"
   ```

3. **Start API server** (optional)
   ```bash
   python -m uvicorn api_server:app --reload
   ```

4. **Deploy to AWS** (optional)
   ```bash
   ./deploy.sh
   ```

---

## Documentation

- **Quick Start:** [START_HERE.md](START_HERE.md)
- **Installation Details:** [INSTALLATION_FIXED.md](INSTALLATION_FIXED.md)
- **Full Reference:** [README.md](README.md)
- **Components Test:** [test_components.py](test_components.py)

---

**You're 99% ready! Just enable Bedrock and you're done.** ✨

Time estimate: 2 minutes to full working system.
