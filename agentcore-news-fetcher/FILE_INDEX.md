# Project File Index

## Quick Reference

| File | Purpose | Type |
|------|---------|------|
| `agent.py` | Main Bedrock agent with tool use | Python Module |
| `agent_tool.py` | News fetching tools | Python Module |
| `api_server.py` | FastAPI REST server | Python Module |
| `verify_setup.py` | Setup verification script | Python Script |
| `requirements.txt` | Python dependencies | Config |
| `Dockerfile` | Container image | Config |
| `docker-compose.yaml` | Local Podman setup | Config |
| `deploy.sh` | AWS deployment script | Shell Script |
| `.env.example` | Environment variables template | Config |
| `.gitignore` | Git ignore patterns | Config |
| `START_HERE.md` | Quick start guide | Documentation |
| `README.md` | Full documentation | Documentation |
| `QUICKSTART.md` | Common commands | Documentation |
| `SETUP_GUIDE.md` | Complete setup guide | Documentation |
| `FILE_INDEX.md` | This file | Documentation |

---

## Detailed File Documentation

### Source Code Files

#### `agent.py` (Core Agent Logic)
```
Purpose: Main AI agent powered by AWS Bedrock
Key Classes:
  - NewsAgent: Main agent with Bedrock integration
Key Functions:
  - __init__: Initialize with model ID
  - run: Execute agent with user message
  - lambda_handler: AWS Lambda handler
Lines: ~200
Dependencies: boto3, agent_tool
Uses Tools: All tools from agent_tool.py
```

**What it does:**
- Connects to AWS Bedrock Claude model
- Implements autonomous agent loop
- Makes tool-use decisions
- Processes tool results
- Returns synthesized responses

**When to modify:**
- Change model ID
- Modify system prompt
- Adjust iteration limits
- Add new tool handling

---

#### `agent_tool.py` (Data Tools)
```
Purpose: All tools for fetching news data
Key Functions:
  - fetch_google_news: Google News RSS
  - fetch_hackernews_top: Hacker News stories
  - get_news_by_category: Categorized news
  - fetch_news_from_rss: Custom RSS feeds
  - process_tool_call: Tool dispatcher
Key Variables:
  - TOOLS: Tool definitions for agent
  - NEWS_SOURCES: Available RSS feeds
Lines: ~350
Dependencies: requests, feedparser, bs4
```

**What it does:**
- Defines all available tools
- Fetches news from multiple sources
- Parses RSS feeds
- Scrapes HTML (for Hacker News)
- Returns structured data

**When to modify:**
- Add new news sources
- Modify tool descriptions
- Change parsing logic
- Add tool parameters

---

#### `api_server.py` (REST Interface)
```
Purpose: FastAPI REST server for agent
Key Classes:
  - NewsRequest: Input model
  - NewsResponse: Output model
Key Functions:
  - startup_event: Initialize agent
  - health_check: Health endpoint
  - fetch_news: News fetching endpoint
  - chat: Chat interface
Key Endpoints:
  - GET /health
  - POST /news
  - POST /chat
  - GET /docs
Lines: ~150
Dependencies: fastapi, uvicorn, pydantic
```

**What it does:**
- Exposes REST API for agent
- Handles HTTP requests
- Manages agent lifecycle
- Provides API documentation
- Logs requests and errors

**When to modify:**
- Add new endpoints
- Change request/response models
- Modify logging
- Add authentication

---

#### `verify_setup.py` (Verification Script)
```
Purpose: Verify all components are working
Key Functions:
  - test_imports: Check Python packages
  - test_aws_credentials: Check AWS access
  - test_bedrock_access: Check Bedrock models
  - test_tools: Test news sources
  - test_environment: Check env vars
  - test_docker: Check Docker/Podman
  - run_all_tests: Master test function
Lines: ~250
Dependencies: All project dependencies
Output: Pass/fail summary
```

**What it does:**
- Validates Python dependencies
- Checks AWS credentials
- Verifies Bedrock access
- Tests news sources
- Checks environment setup
- Verifies Docker/Podman

**When to run:**
- Initial setup
- Before deployment
- Troubleshooting issues

---

### Configuration Files

#### `requirements.txt` (Python Dependencies)
```
Contents:
- boto3 (1.34.91): AWS SDK
- botocore (1.34.91): AWS core libraries
- requests (2.31.0): HTTP client
- beautifulsoup4 (4.12.2): HTML parsing
- feedparser (6.0.10): RSS parsing
- python-dotenv (1.0.0): Environment variables
- fastapi (0.104.1): REST framework
- uvicorn (0.24.0): ASGI server
- pydantic (2.5.0): Data validation
Used by: pip install -r requirements.txt
```

**How to modify:**
- Add packages: `pip install <pkg>` then `pip freeze > requirements.txt`
- Remove packages: Edit file and run `pip install -r requirements.txt`
- Update versions: Edit version numbers, then reinstall

---

#### `Dockerfile` (Container Image)
```
Base Image: python:3.11-slim
Architecture: Multi-platform (arm64 for M1)
Layer 1: System setup
  - Install system dependencies
  - Set working directory
Layer 2: Python dependencies
  - Copy requirements.txt
  - Install Python packages
Layer 3: Application
  - Copy Python source files
  - Expose port 8000
Layer 4: Health check
  - Define health check endpoint
Lines: ~30
Optimization: Multi-stage build, minimal size
```

**What it does:**
- Creates container image
- Installs dependencies
- Sets up application
- Enables health checks
- M1 Mac optimized

**Configuration:**
- Base image: `python:3.11-slim`
- Port: 8000
- Work dir: `/app`
- Health check: curl to /health

---

#### `docker-compose.yaml` (Local Setup)
```
Services:
  - news-agent: Main application service
Volumes:
  - AWS credentials mount (read-only)
  - Source code mount
Environment:
  - AWS_REGION
  - MODEL_ID
  - LOG_LEVEL
Ports:
  - 8000:8000 (API)
Resources:
  - Limits: 2 CPUs, 2GB RAM
  - Reservations: 1 CPU, 1GB RAM
```

**What it does:**
- Defines container orchestration
- Maps ports and volumes
- Sets environment variables
- Manages resource limits
- Enables hot reload

**Usage:**
```bash
podman-compose up --build
podman-compose down
```

---

#### `.env.example` (Environment Template)
```
Sections:
1. AWS Configuration
   - AWS_REGION
   - AWS_PROFILE
2. Bedrock Model Configuration
   - MODEL_ID
3. Server Configuration
   - HOST
   - PORT
4. Logging Configuration
   - LOG_LEVEL
   - LOG_FORMAT
5. Agent Configuration
   - MAX_ITERATIONS
   - MAX_TOKENS
   - TEMPERATURE
6. Optional: Feeds, Cache, Database
```

**How to use:**
1. Copy: `cp .env.example .env`
2. Edit: `nano .env`
3. Load: `source .env`

---

#### `.gitignore` (Git Ignore Patterns)
```
Categories:
- Python artifacts: __pycache__, .egg-info, etc.
- Virtual environments: venv/, env/
- IDE: .vscode/, .idea/
- Credentials: .env, credentials.json
- Build artifacts: lambda_package/, dist/
- OS files: .DS_Store, Thumbs.db
- Logs: *.log
- Temp: *.tmp, *.bak
```

**What it prevents:**
- Committing node_modules
- Leaking credentials
- Including OS files
- Committing build artifacts

---

### Deployment Files

#### `deploy.sh` (AWS Deployment)
```
Script Stages:
1. Setup: Check AWS CLI, region
2. IAM: Create role, attach policies
3. Package: Create Python environment, ZIP
4. Lambda: Create/update Lambda function
5. API Gateway: Create API, resources
6. Output: Display endpoints

Status Messages:
- 🚀 Starting
- 📋 Creating role
- 🔑 Attaching policies
- 📦 Creating package
- 🔧 Creating function
- 🌐 Setting up API
- 🎉 Complete

Output: API endpoint URL
Error Handling: set -e (exit on error)
```

**What it does:**
- Automates AWS deployment
- Creates required IAM role
- Packages Python code
- Creates Lambda function
- Sets up API Gateway
- Provides endpoint URL

**How to use:**
```bash
chmod +x deploy.sh
./deploy.sh
```

---

### Documentation Files

#### `START_HERE.md` (Quick Start)
```
Sections:
1. Overview: What the project does
2. Quick Start: 3 options
   - Local Python
   - Podman M1 Mac
   - AWS Lambda
3. Project Structure
4. Key Concepts
5. Deployment Options (comparison table)
6. Extending Project
7. Environment Variables
8. Troubleshooting
9. Next Steps

Key Points:
- Fastest to understand
- Minimal setup info
- Links to detailed docs
- Quick test commands
```

**Best for:**
- First-time users
- Quick overview
- Decision making
- Fast setup

---

#### `README.md` (Full Documentation)
```
Sections:
1. Overview with features
2. Architecture diagram
3. Prerequisites (system, AWS, account)
4. Installation (3 options)
5. Usage (3 ways)
6. Configuration reference
7. API endpoints (5 endpoints)
8. Tools reference (4 tools)
9. Extending project
10. Deployment guides (4 options)
11. Monitoring & debugging
12. Performance tuning
13. Troubleshooting
14. Roadmap
15. Support & resources

Features:
- Complete reference
- Detailed examples
- Troubleshooting
- Performance tips
```

**Best for:**
- Detailed information
- Complete reference
- Troubleshooting
- Production setup

---

#### `QUICKSTART.md` (Common Commands)
```
Sections:
1. 30-second setup (3 options)
2. Common commands (categorized)
   - Development
   - Docker/Podman
   - AWS
   - Testing
3. Typical workflows (4 scenarios)
4. Quick troubleshooting
5. Performance commands
6. Advanced options
7. Documentation files
8. Useful links

Format:
- Bash code blocks
- Minimal explanation
- Copy-paste ready
```

**Best for:**
- Quick command reference
- Copy-paste commands
- Common workflows
- Terminal users

---

#### `SETUP_GUIDE.md` (Complete Setup)
```
Sections:
1. Overview
2. Prerequisites (system, AWS, IAM)
3. Local Development (5 steps)
4. Podman Setup (4 steps)
5. AWS Deployment (5 steps)
6. Verification (2 ways)
7. Configuration reference
8. Troubleshooting reference
9. Next steps
10. File checklist

Features:
- Step-by-step instructions
- Complete prerequisites
- Multiple platforms
- Verification steps
- Checklist
```

**Best for:**
- Initial setup
- Step-by-step guidance
- First-time deployment
- Configuration

---

#### `FILE_INDEX.md` (This File)
```
Sections:
1. Quick reference table
2. Detailed documentation
   - Source code files
   - Configuration files
   - Deployment files
   - Documentation files
3. Cross-references

Features:
- Table format for overview
- Detailed descriptions
- File purposes
- Modification guidance
```

**Best for:**
- Understanding project structure
- Finding files
- Understanding dependencies
- Modification planning

---

## File Dependencies

### Import Graph
```
agent.py
  ├─ boto3 (AWS SDK)
  ├─ json (logging)
  ├─ agent_tool (TOOLS, process_tool_call)
  └─ logging

agent_tool.py
  ├─ requests (fetch)
  ├─ feedparser (RSS)
  ├─ bs4 (HTML parsing)
  ├─ json (serialization)
  └─ datetime (timestamps)

api_server.py
  ├─ fastapi
  ├─ uvicorn
  ├─ os (env vars)
  ├─ json
  ├─ logging
  ├─ agent (NewsAgent)
  └─ pydantic (models)

verify_setup.py (standalone)
  ├─ subprocess (tool checking)
  ├─ boto3 (AWS checking)
  ├─ All project modules (import checking)
  └─ sys (exit codes)
```

### Data Flow
```
User Request
    ↓
api_server.py (FastAPI)
    ↓
agent.py (NewsAgent)
    ├─ bedrock-runtime (AWS)
    └─ agent_tool.py (Tools)
        ├─ requests (HTTP)
        ├─ feedparser (RSS)
        └─ bs4 (HTML)
    ↓
Response (JSON)
```

---

## File Sizes

| File | Lines | Size |
|------|-------|------|
| agent.py | ~200 | ~7 KB |
| agent_tool.py | ~350 | ~12 KB |
| api_server.py | ~150 | ~5 KB |
| verify_setup.py | ~250 | ~9 KB |
| Dockerfile | ~30 | ~1 KB |
| docker-compose.yaml | ~25 | ~1 KB |
| deploy.sh | ~180 | ~7 KB |
| requirements.txt | ~9 lines | <1 KB |
| START_HERE.md | ~200 | ~8 KB |
| README.md | ~500 | ~20 KB |
| QUICKSTART.md | ~350 | ~12 KB |
| SETUP_GUIDE.md | ~400 | ~16 KB |
| FILE_INDEX.md | ~400 | ~15 KB |

**Total: ~3,500 lines of code/docs**

---

## File Organization Strategy

```
agentcore-news-fetcher/
├── Core Application
│   ├── agent.py (main logic)
│   ├── agent_tool.py (data tools)
│   └── api_server.py (REST API)
├── Development
│   ├── requirements.txt
│   ├── Dockerfile
│   └── docker-compose.yaml
├── Deployment
│   ├── deploy.sh
│   └── (future: terraform/)
├── Configuration
│   ├── .env.example
│   └── .gitignore
├── Documentation
│   ├── START_HERE.md
│   ├── README.md
│   ├── QUICKSTART.md
│   ├── SETUP_GUIDE.md
│   └── FILE_INDEX.md
└── Utilities
    └── verify_setup.py
```

---

## Modification Quick Guide

### To add a new news source:
1. Edit `agent_tool.py`
2. Create fetch function
3. Register in TOOLS
4. Add to process_tool_call()
5. Test: python verify_setup.py

### To change the model:
1. Edit `agent.py` line: `model_id = "..."`
2. Or set env var: `export MODEL_ID=anthropic.claude-3-opus-20240229`

### To add an API endpoint:
1. Edit `api_server.py`
2. Add @app.post() or @app.get()
3. Define request/response models
4. Test: python -m uvicorn api_server:app

### To deploy to AWS:
1. Run: `./deploy.sh`
2. Or manual steps in README.md

### To configure environment:
1. Copy: `cp .env.example .env`
2. Edit values in `.env`
3. Source: `source .env`

---

## Version Tracking

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | Feb 2026 | Initial release |
| - | - | Bedrock integration |
| - | - | News tools |
| - | - | REST API |
| - | - | AWS deployment |

---

## Next Additions (Roadmap)

Files to add:
- `terraform/main.tf` - IaC for AWS
- `tests/test_agent.py` - Unit tests
- `tests/test_tools.py` - Tool tests
- `helm/values.yaml` - Kubernetes
- `docs/architecture.md` - Architecture docs
- `.github/workflows/deploy.yml` - CI/CD
- `terraform/aws_-iam.tf` - IAM setup
- `scripts/load_test.lua` - Performance testing

---

**Last Updated:** February 2026
**Project Version:** 1.0.0
**Total Files:** 15
**Total Lines of Code/Docs:** 3,500+
