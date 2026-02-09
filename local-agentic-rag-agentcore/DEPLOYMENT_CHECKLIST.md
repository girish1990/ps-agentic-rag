# Agent Core - Deployment Checklist

## ✅ Pre-Deployment Verification

### Local Development Environment
- [x] Podman 5.7.1 installed and verified
- [x] Podman Compose configured  
- [x] PostgreSQL 16 container running
- [x] pgvector extension enabled
- [x] Database schema initialized
- [x] All Python packages installed
- [x] OpenAI API key configured
- [x] AWS credentials authenticated
- [x] Test suite: 8/8 passing

### Configuration Files
- [x] `.env` file with API keys
- [x] `docker-compose.yaml` updated for Podman
- [x] `aws/deploy.sh` configured for Podman
- [x] `aws/init-agent-core.sh` updated
- [x] `aws/cloudformation-rds.yaml` ready
- [x] `aws/Dockerfile` prepared

### Scripts & Documentation
- [x] `verify-setup.sh` - Prerequisites checker
- [x] `start-dev.sh` - Development environment startup
- [x] `test-setup.sh` - Comprehensive test suite
- [x] `build-image.sh` - Container image builder
- [x] `PODMAN_SETUP_COMPLETE.md` - Setup documentation
- [x] `QUICK_START.md` - Quick reference guide
- [x] `DEPLOYMENT_CHECKLIST.md` - This file

### Application Components
- [x] `agent.py` - Agentic RAG implementation (syntax: valid)
- [x] `ingest.py` - PDF ingestion pipeline (syntax: valid)
- [x] `init_db.py` - Database initialization (syntax: valid)
- [x] `check_db.py` - Database verification
- [x] Sample PDF: `arcade-ev-brochure.pdf` (676KB)

---

## 🚀 Deployment Steps

### Phase 1: Local Testing (Completed ✅)
```bash
# 1. Run verification
bash verify-setup.sh

# 2. Run test suite
bash test-setup.sh

# 3. Start development
bash start-dev.sh

# 4. Test agent
python agent.py
```

**Status:** All tests passing ✓

### Phase 2: Build Container Image (Next)
```bash
# Build for local testing
bash build-image.sh

# Select: Local build only (don't push yet)
```

**Deliverable:** `agentic-rag-agent:latest` image

### Phase 3: AWS Deployment (When Ready)

#### Prerequisites
- [ ] Request IAM policy update from AWS admin
- [ ] Ensure CloudFormation permissions granted
- [ ] Verify ECR access available
- [ ] Confirm ECS permissions configured

#### Deployment Commands
```bash
# Navigate to AWS directory
cd aws/

# Option 1: Interactive deployment
./deploy.sh

# Option 2: Full automated
./deploy.sh full

# Option 3: Step-by-step
./deploy.sh check        # Prerequisites
./deploy.sh infra        # Create RDS
./deploy.sh ecr          # Setup repository
./deploy.sh image        # Build & push image
./deploy.sh secrets      # Store credentials
```

**Expected Output:**
- ✅ CloudFormation stack created
- ✅ RDS PostgreSQL instance running
- ✅ ECR repository created
- ✅ Container image pushed
- ✅ Secrets stored in Secrets Manager

### Phase 4: Post-Deployment Verification
```bash
# Check CloudFormation stack
aws cloudformation describe-stacks \
  --stack-name agentic-rag-stack-dev \
  --region us-east-1

# Verify RDS instance
aws rds describe-db-instances \
  --db-instance-identifier agentic-rag-db-dev

# Check ECR image
aws ecr list-images \
  --repository-name agentic-rag-agent \
  --region us-east-1

# View application logs
aws logs tail /aws/ecs/agentic-rag
```

---

## 🔍 System Status

### Local Components
| Component | Version | Status | Location |
|-----------|---------|--------|----------|
| Podman | 5.7.1 | ✅ Running | /opt/homebrew/bin/podman |
| PostgreSQL | 16.11 | ✅ Running | localhost:5433 |
| pgvector | Latest | ✅ Enabled | - |
| Python | 3.13.2 | ✅ Installed | - |
| AWS CLI | 2.17.48 | ✅ Configured | - |

### AWS Infrastructure (Pending)
| Resource | Type | Status | Region |
|----------|------|--------|--------|
| RDS | PostgreSQL 16 | ⏳ Pending | us-east-1 |
| ECR | Container Registry | ⏳ Pending | us-east-1 |
| ECS | Fargate Cluster | ⏳ Pending | us-east-1 |
| Secrets Manager | Secret Store | ⏳ Pending | us-east-1 |

### Credentials & Access
| Item | Value | Status |
|------|-------|--------|
| AWS Account | 992350137059 | ✅ Verified |
| AWS User | BedrockAPIKey-830q | ✅ Authenticated |
| AWS Region | us-east-1 | ✅ Configured |
| OpenAI API Key | sk-proj-... (167 chars) | ✅ Configured |
| Database Password | password123 | ✅ Set |

---

## 📊 Testing Results

### Unit Tests (test-setup.sh)
```
✓ Database Connection ..................... PASS
✓ Pgvector Extension ...................... PASS
✓ Knowledge Base Schema ................... PASS
✓ Python Package Imports .................. PASS
✓ OpenAI API Configuration ............... PASS
✓ Agent Script Syntax ..................... PASS
✓ Ingest Script Syntax .................... PASS
✓ AWS Configuration ....................... PASS

Results: 8/8 PASSED
```

### System Verification (verify-setup.sh)
```
✓ Podman installed: 5.7.1
✓ Podman Compose available
✓ AWS CLI installed: aws-cli/2.17.48
✓ AWS authenticated
✓ Python installed: 3.13.2
✓ All required packages installed
✓ Database container running
✓ Environment files configured
✓ All required files present
✓ Deployment scripts executable

Results: All systems ready ✓
```

---

## ⚠️ Known Issues & Solutions

### Issue 1: OpenAI API SSL Certificate Error
**Status:** Known, workaround available
**Solution:** 
```bash
export PYTHONHTTPSVERIFY=0
python ingest.py
```
**Notes:** Occurs when running behind corporate proxy

### Issue 2: AWS CloudFormation Access Denied
**Status:** Expected without IAM policy
**Solution:**
- Request IAM policy update from AWS administrator
- Policy needed: CloudFormation, RDS, ECR, ECS, IAM, EC2

### Issue 3: Database Connection Timeout
**Status:** Rare, usually resolves with restart
**Solution:**
```bash
podman stop local-rag-db
podman start local-rag-db
```

---

## 📝 Important Notes

### Security Considerations
- ⚠️ Database password in `.env` is for local dev only
- ⚠️ OpenAI API key stored locally - keep secure
- ⚠️ AWS credentials in environment - use IAM roles in production
- ✅ AWS Secrets Manager will secure credentials at deployment

### Performance Expectations
- Database queries: < 500ms (local)
- Vector similarity search: < 1s (3-result limit)
- Agent response time: 2-5s (including LLM call)
- Container startup: 10-15 seconds

### Scaling Strategy
- **Dev:** Single PostgreSQL container
- **Staging:** RDS with automated backups
- **Production:** RDS Multi-AZ with read replicas + ECS cluster

---

## 🎯 Success Criteria

✅ **Setup Complete When:**
1. All local tests pass (8/8)
2. Agent responds to queries
3. Database persists data
4. Podman image builds successfully
5. AWS credentials authenticated

✅ **Deployment Complete When:**
1. CloudFormation stack created
2. RDS instance accessible
3. Image pushed to ECR
4. ECS task running
5. Agent responding to requests in AWS

---

## 📞 Quick Help

### Check Database Status
```bash
podman ps | grep local-rag-db
```

### View Recent Errors
```bash
podman logs local-rag-db | tail -50
```

### Reset Everything
```bash
podman stop local-rag-db
podman rm local-rag-db
podman volume rm local-agentic-rag-agentcore_postgres_data
podman-compose up -d
python init_db.py --host localhost --user admin --password password123 --database vectors_db --port 5433
```

### Get AWS Account Info
```bash
aws sts get-caller-identity
aws configure get region
```

### List Available Images
```bash
podman images
podman ps -a
```

---

## 📅 Timeline

| Phase | Status | Completed | Duration |
|-------|--------|-----------|----------|
| Setup & Verification | ✅ | Jan 20, 2026 | Complete |
| Local Testing | ✅ | Jan 20, 2026 | Complete |
| Build Scripts | ✅ | Jan 20, 2026 | Complete |
| Documentation | ✅ | Jan 20, 2026 | Complete |
| Container Build | ⏳ | Pending | ~5 min |
| AWS Deployment | ⏳ | Pending | ~15 min |
| Production Validation | ⏳ | Pending | ~10 min |

---

**Last Updated:** January 20, 2026  
**Status:** ✅ Local Environment Ready | ⏳ AWS Deployment Pending  
**Next Action:** Build container image and deploy to AWS
