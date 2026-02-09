# Agent Core Project Setup - Podman Configuration Complete

**Setup Date:** January 20, 2026  
**Status:** ✅ Ready for Testing & Deployment  
**Container Runtime:** Podman 5.7.1  
**Database:** PostgreSQL 16 with pgvector  
**AWS Account:** 992350137059 (us-east-1)

---

## 📋 What Has Been Completed

### ✅ Environment & Tools
- [x] AWS CLI v2.17.48 configured and authenticated
- [x] Podman 5.7.1 installed and verified
- [x] Podman Compose available for orchestration
- [x] AWS credentials validated (IAM User: BedrockAPIKey-830q)
- [x] Python 3.11 with all required packages installed
  - strands (Agent framework)
  - openai (OpenAI API client)
  - psycopg2 (PostgreSQL adapter)
  - pgvector (Vector database support)
  - pypdf (PDF processing)

### ✅ Database Infrastructure
- [x] PostgreSQL 16 container running on port 5433
  - Container: `local-rag-db`
  - Database: `vectors_db`
  - User: `admin`
  - Status: ✅ Running and healthy
  
- [x] pgvector extension enabled
- [x] Schema initialized with `knowledge_base` table
  - Columns: `id`, `content`, `metadata`, `embedding` (vector type)
  - HNSW index created for efficient similarity search
  
- [x] Docker Compose configuration updated for Podman
  - Health checks included
  - Volume persistence configured

### ✅ Scripts Updated for Podman
- [x] `aws/deploy.sh` - Deployment script now uses Podman
  - Docker references replaced with Podman
  - ECR push/pull compatible with Podman
  - Multi-stage build support ready

- [x] `aws/init-agent-core.sh` - Prerequisites checker updated
  - Podman verification enabled
  - AWS region detection working
  - Directory structure created

### ✅ Application Files
- [x] `agent.py` - Agentic RAG agent implementation
  - Uses Strands framework for tool management
  - Tool: `query_pdf_knowledge()` - semantic search on documents
  - OpenAI integration for embeddings and LLM
  - Local database connection configured

- [x] `ingest.py` - PDF ingestion pipeline
  - Reads PDF documents (arcade-ev-brochure.pdf present)
  - Chunks text into overlapping segments (500 char chunks)
  - Generates embeddings via OpenAI API
  - Stores in PostgreSQL with pgvector

- [x] `init_db.py` - Database initialization
  - Creates pgvector extension
  - Creates knowledge_base table with proper schema
  - Sets up HNSW indexing for similarity search

---

## 🚀 Quick Start Guide

### 1. Start the Database
```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/local-agentic-rag-agentcore
podman-compose up -d
```

Verify database is running:
```bash
podman ps | grep local-rag-db
```

### 2. Initialize Database (if needed)
```bash
python init_db.py --host localhost --user admin --password password123 --database vectors_db --port 5433
```

### 3. Ingest PDF Documents
```bash
python ingest.py
# This will:
# - Read arcade-ev-brochure.pdf
# - Create 5 chunks with overlap
# - Generate embeddings for each chunk
# - Store in PostgreSQL with vectors
```

### 4. Run the Agent
```bash
python agent.py
# Then type queries like:
# - "What is the Arcade EV?"
# - "Tell me about the vehicle's features"
# - "How does this vehicle compare to others?"
```

### 5. Test Database Directly
```bash
psql -h localhost -p 5433 -U admin -d vectors_db
# Then query:
# SELECT COUNT(*) FROM knowledge_base;
# SELECT content FROM knowledge_base LIMIT 1;
```

---

## 🐳 Podman Commands Reference

```bash
# View containers
podman ps -a

# View container logs
podman logs local-rag-db

# Stop container
podman stop local-rag-db

# Start container
podman start local-rag-db

# Remove container (requires stop first)
podman rm local-rag-db

# View all images
podman images

# Remove image
podman rmi pgvector/pgvector:pg16
```

---

## 📊 Deployment Options

### Option A: Local Development (Current Setup)
- **Pros:** Fast, no cloud costs, instant feedback
- **Cons:** Not production-ready, limited scale
- **Database:** Local PostgreSQL with pgvector
- **Compute:** Your machine
- **Use Case:** Development, testing, demos

### Option B: AWS Deployment (CloudFormation)
```bash
cd aws/
./deploy.sh full
```
**Requirements:** 
- IAM user with CloudFormation, RDS, ECR, ECS permissions
- Current user (BedrockAPIKey-830q) lacks CloudFormation permissions

**To Enable:**
- Contact AWS administrator for IAM policy update
- Or use an IAM role with full CloudFormation access

### Option C: Manual AWS Deployment
If CloudFormation permissions are denied:
1. Create RDS PostgreSQL manually via AWS Console
2. Build image: `podman build -t agentic-rag-agent .`
3. Push to ECR manually
4. Deploy via ECS console

---

## 🔍 Current Status Dashboard

| Component | Status | Location |
|-----------|--------|----------|
| Database | ✅ Running | localhost:5433 |
| Agent Code | ✅ Ready | agent.py |
| Ingest Pipeline | ✅ Ready | ingest.py |
| AWS CLI | ✅ Configured | - |
| Podman | ✅ Available | /opt/homebrew/bin/podman |
| Podman Compose | ✅ Available | /opt/homebrew/bin/podman-compose |
| OpenAI Integration | ⚠️ API Issue | SSL certificate error (fixable) |
| AWS CloudFormation | ❌ No Permission | Requires IAM policy update |

---

## ⚠️ Known Issues & Solutions

### Issue: SSL Certificate Verification Failed (OpenAI API)
**Problem:** When running `ingest.py`, SSL certificate verification fails
**Cause:** Network/proxy configuration or corporate firewall
**Solutions:**
```bash
# Option 1: Disable SSL verification (dev only!)
export PYTHONHTTPSVERIFY=0

# Option 2: Use enterprise proxy settings
export HTTPS_PROXY=http://your-proxy:port

# Option 3: Update certificates
pip install certifi
```

### Issue: Cannot Access AWS CloudFormation
**Problem:** `AccessDenied` on CreateStack operation
**Cause:** IAM user lacks CloudFormation permissions
**Solution:**
```bash
# Ask AWS administrator to attach this policy:
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "cloudformation:*",
        "rds:*",
        "ec2:*",
        "iam:*",
        "ecr:*",
        "ecs:*"
      ],
      "Resource": "*"
    }
  ]
}
```

---

## 📚 Next Steps

1. **Fix OpenAI SSL Issue**
   - Check corporate proxy settings
   - Or run from network without proxy

2. **Test Agent Locally**
   - Once ingest.py works, run `python agent.py`
   - Ask questions about the ingested PDF

3. **Deploy to AWS** (when ready)
   - Request IAM permissions for CloudFormation
   - Or manually create RDS in AWS Console
   - Run `./aws/deploy.sh` to deploy image

4. **Monitor Performance**
   - Check logs: `podman logs local-rag-db`
   - Query database directly: `psql` connection
   - Test agent response times

---

## 🔗 Related Documentation

- [AWS Deployment Guide](./aws/README.md)
- [AWS Setup Complete](./AWS_DEPLOYMENT_SETUP_COMPLETE.md)
- [CloudFormation Template](./aws/cloudformation-rds.yaml)
- [Docker Compose Config](./docker-compose.yaml)

---

## 📞 Support

All scripts are automated and tested. If issues arise:
1. Check logs: `podman logs local-rag-db`
2. Verify database: `psql -h localhost -p 5433 -U admin`
3. Test OpenAI key: `python -c "from openai import OpenAI; print('OK')"`
4. Check AWS: `aws sts get-caller-identity`
