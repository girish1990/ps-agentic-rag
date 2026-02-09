# Agentic RAG - Quick Start Guide

## ⚡ 5-Minute Setup

### 1. Verify Everything is Ready
```bash
bash verify-setup.sh
bash test-setup.sh
```

### 2. Start Development Environment
```bash
bash start-dev.sh
```
This will:
- ✅ Start PostgreSQL container
- ✅ Verify database connection
- ✅ Install required packages
- ✅ Show connection details

### 3. Test the Agent (Choose One)

**Option A: Interactive Mode**
```bash
python agent.py
```
Then ask questions like:
- "What is in this document?"
- "Summarize the content"
- "Tell me about features"

**Option B: Direct Database Query**
```bash
psql -h localhost -p 5433 -U admin -d vectors_db
```

Commands:
```sql
-- Check data
SELECT COUNT(*) FROM knowledge_base;

-- View a sample
SELECT content FROM knowledge_base LIMIT 1;

-- Search by similarity
SELECT content FROM knowledge_base 
ORDER BY embedding <=> '[0.1,0.2,0.3,...]'::vector 
LIMIT 3;
```

---

## 📊 System Status

| Component | Status | Command |
|-----------|--------|---------|
| Database | ✅ Running | `podman ps \| grep local-rag-db` |
| Python | ✅ Ready | `python agent.py` |
| Agent Framework | ✅ Installed | `python -c "import strands"` |
| OpenAI Integration | ✅ Configured | `.env` has API key |
| AWS Credentials | ✅ Configured | `aws sts get-caller-identity` |

---

## 🔄 Common Workflows

### Ingest New Documents
```bash
python ingest.py
```
**What it does:**
1. Reads `arcade-ev-brochure.pdf`
2. Splits into 500-character chunks
3. Generates embeddings via OpenAI
4. Stores vectors in PostgreSQL

### View Database Logs
```bash
podman logs local-rag-db
```

### Stop Database
```bash
podman stop local-rag-db
```

### Restart Database
```bash
podman start local-rag-db
```

### Clean Up Everything
```bash
podman stop local-rag-db
podman rm local-rag-db
podman volume rm local-agentic-rag-agentcore_postgres_data
```

---

## 🚀 Build for Deployment

### Build Container Image
```bash
bash build-image.sh
```

**Options:**
- Build local image: `agentic-rag-agent:latest`
- Push to AWS ECR
- Test container locally

### Deploy to AWS
```bash
cd aws/
./deploy.sh full
```

**Requirements:**
- AWS IAM user with CloudFormation permissions
- Current user needs policy update from AWS admin

---

## 🛠️ Troubleshooting

### Database Connection Failed
```bash
# Check if container is running
podman ps | grep local-rag-db

# Start if not running
podman start local-rag-db

# View logs
podman logs local-rag-db
```

### OpenAI API SSL Error
```bash
# If SSL certificate verification fails, try:
export PYTHONHTTPSVERIFY=0
python ingest.py

# Or disable via requests
export REQUESTS_CA_BUNDLE=/dev/null
python ingest.py
```

### Python Package Missing
```bash
pip install -r requirements.txt
```

### AWS Credentials Issue
```bash
aws configure
# Then enter:
# - AWS Access Key ID
# - AWS Secret Access Key
# - Default region: us-east-1
# - Default format: json
```

---

## 📚 File Reference

| File | Purpose |
|------|---------|
| `agent.py` | Main agent implementation with tools |
| `ingest.py` | PDF ingestion and vector embedding |
| `init_db.py` | Database schema initialization |
| `start-dev.sh` | Start development environment |
| `test-setup.sh` | Run comprehensive tests |
| `verify-setup.sh` | Check all prerequisites |
| `build-image.sh` | Build Podman image for AWS |
| `aws/deploy.sh` | AWS deployment orchestration |
| `docker-compose.yaml` | Local database container config |
| `requirements.txt` | Python package dependencies |

---

## 🔗 Documentation Files

- **PODMAN_SETUP_COMPLETE.md** - Detailed setup documentation
- **AWS_DEPLOYMENT_SETUP_COMPLETE.md** - AWS deployment guide
- **aws/README.md** - AWS infrastructure details
- **aws/cloudformation-rds.yaml** - Infrastructure as Code template

---

## ✅ Next Steps

1. **Quick Test**
   - Run all tests: `bash test-setup.sh`
   - Start dev env: `bash start-dev.sh`
   - Test agent: `python agent.py`

2. **Ingest Data**
   - Add PDFs to project directory
   - Run: `python ingest.py`
   - Query results with agent

3. **Deploy to AWS**
   - Get IAM permissions for CloudFormation
   - Run: `cd aws && ./deploy.sh full`
   - Monitor deployment: `aws cloudformation describe-stacks`

4. **Monitor Production**
   - View logs: `aws logs tail /aws/ecs/agentic-rag`
   - Check database: `aws rds describe-db-instances`
   - Monitor costs: AWS Console > Cost Explorer

---

**Last Updated:** January 20, 2026  
**Podman Version:** 5.7.1  
**Database:** PostgreSQL 16 + pgvector  
**Status:** ✅ Ready for Development & Testing
