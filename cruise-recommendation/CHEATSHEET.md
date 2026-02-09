# 🚀 OpenSearch RAG - Quick Reference Cheat Sheet

## ⚡ 5-Minute Setup

```bash
# 1. Navigate & setup
cd cruise-recommendation && python3 -m venv venv && source venv/bin/activate

# 2. Install & configure
pip install -r requirements.txt
echo "OPENAI_API_KEY=sk-your-key-here" >> .env

# 3. Start services
docker-compose up -d

# 4. Initialize & ingest
python init_opensearch.py && python ingest_cruise_data.py

# 5. Run agent
python agent_opensearch.py
```

---

## 🎯 Example Queries

```
"cruises in spring with kids friendly excursions"
→ Returns: Disney Magic, Royal Caribbean, Carnival

"Find affordable family cruises under $1500"
→ Returns: Carnival $999, Norwegian $1500

"Caribbean cruises with snorkeling and water activities"
→ Returns: All Caribbean cruises sorted by activity match

"Show me cruises with aqua park and kids clubs"
→ Returns: Royal Caribbean, Disney Magic, Norwegian

"What's the best spring cruise for children?"
→ Uses semantic understanding + ranking
```

---

## 🏗️ Architecture at a Glance

```
Query → OpenAI Embeddings → OpenSearch Hybrid Search
         │                   ├─ BM25 (40%)
         │                   └─ Vector (60%)
         └─→ Strands Agent → LLM Response
```

---

## 📊 Key Files

| File | What it does | When to use |
|------|-------------|------------|
| `agent_opensearch.py` | The main agent with search tools | **Run this to interact** |
| `init_opensearch.py` | Creates OpenSearch index | Run once to setup |
| `ingest_cruise_data.py` | Loads cruise data into OpenSearch | Run once after init |
| `verify_setup.py` | Checks if everything is configured | Run to debug issues |
| `docker-compose.yaml` | Starts OpenSearch + PostgreSQL | Run once: `docker-compose up -d` |

---

## 🔧 Common Commands

```bash
# Start services
docker-compose up -d

# Check services running
docker ps

# View logs
docker logs opensearch-node
docker logs local-rag-db

# Run agent
python agent_opensearch.py

# Verify setup
python verify_setup.py

# Stop services
docker-compose down

# View data in OpenSearch Dashboards
# Open: https://localhost:5601
# Login: admin / Admin@123
```

---

## 🎓 Concepts Quick Guide

### Hybrid Search
**BM25 + Vector = Better Results**
- BM25: Keyword matching (fast, exact)
- Vector: Semantic matching (smart, context-aware)
- Combined: Best of both worlds

### Vector Embeddings
**Text → Numbers → Meaning**
- "kids activities" → [0.234, -0.512, ...] (1536 dimensions)
- Similar meaning = Similar numbers = High relevance

### HNSW Algorithm
**Fast nearest neighbor search**
- Finds similar vectors quickly
- Powers semantic search in OpenSearch

### RAG Pattern
**Retrieve + Augment + Generate**
1. Retrieve relevant docs from OpenSearch
2. Pass to LLM (GPT-4o)
3. Generate response with context

---

## 🧪 Quick Tests

### Test 1: OpenSearch Running?
```bash
curl -u admin:Admin@123 -k https://localhost:9200/ | grep version
```

### Test 2: Data Ingested?
```bash
curl -u admin:Admin@123 -k https://localhost:9200/cruises/_count
```

### Test 3: OpenAI API Working?
```bash
python -c "
from openai import OpenAI
import os
from dotenv import load_dotenv
load_dotenv()
client = OpenAI(api_key=os.getenv('OPENAI_API_KEY'))
print(client.embeddings.create(input='test', model='text-embedding-3-small').data[0].embedding[:3])
"
```

---

## ⚙️ Configuration Tweaks

### Adjust Search Weights
```python
# In agent_opensearch.py, find this line:
"boost": 0.4  # BM25 weight (change this)

# Weights should sum to 1.0:
# 0.4 BM25 + 0.6 Vector = 100% (current)
# 0.5 BM25 + 0.5 Vector = balanced
# 0.7 BM25 + 0.3 Vector = keyword-focused
```

### Boost Important Fields
```python
# In agent_opensearch.py, find:
"fields": [
    "cruise_name^3",      # Boost name 3x
    "kids_excursions^2",  # Boost 2x
    "description",        # Normal
]
# Higher numbers = higher importance
```

### Adjust Result Count
```python
# In agent_opensearch.py:
"size": 5,  # Change to get more/fewer results
```

---

## 🐛 Troubleshooting Quick Fixes

| Problem | Solution |
|---------|----------|
| "Connection refused" | `docker-compose up -d` |
| "Index not found" | `python init_opensearch.py && python ingest_cruise_data.py` |
| "OPENAI_API_KEY not set" | Add key to .env file |
| "Slow responses" | Wait for embeddings (~1s per query) |
| "No results" | Try simpler query, check data ingested |

---

## 📈 Expected Performance

| Operation | Time | Notes |
|-----------|------|-------|
| Query embedding | 0.5s | OpenAI API |
| Search in OpenSearch | 0.1s | Fast local search |
| Agent response | 1-2s | Full end-to-end |
| Ingest 8 cruises | 3-5min | Includes embeddings |

---

## 🎯 Hybrid Search Example

```
Query: "spring cruises with kids activities"

BM25 Search (40%):
├─ Matches "spring" → Score 8
├─ Matches "kids" → Score 8
├─ Matches "activities" → Score 7
└─ Final BM25: 7.7/10

Vector Search (60%):
├─ "kids activities" embedding matches "kids club" → 0.95
├─ "spring" semantic match → 0.92
└─ Final Vector: 0.94/1.0

Combined Score:
= (0.4 × 7.7) + (0.6 × 0.94)
= 3.08 + 0.564
= 3.644 (normalized ranking)

Result: Top matching cruises returned
```

---

## 📚 Documentation Map

```
START HERE
    ↓
README.md (overview)
    ↓
QUICKSTART.md (step-by-step setup)
    ↓
    ├─→ Want to understand how? 
    │   └─→ HYBRID_SEARCH_EXPLAINED.md
    │
    ├─→ Want technical details?
    │   └─→ OPENSEARCH_SETUP_GUIDE.md
    │
    └─→ Want architecture overview?
        └─→ PROJECT_SUMMARY.md
```

---

## 🔑 API Keys & Credentials

### OpenAI (Required)
- Get at: https://platform.openai.com/api-keys
- Free trial: $5 credit
- Usage: ~$0.01 per 10K cruises

### OpenSearch Credentials (In Docker)
- Username: `admin`
- Password: `Admin@123`
- URL: `https://localhost:9200`

### PostgreSQL Credentials (In Docker)
- Host: `localhost`
- Port: `5433`
- User: `admin`
- Password: `password123`
- Database: `vectors_db`

---

## 🚀 Deployment Paths

### Local (Current)
```
Your Computer
├─ Docker Desktop
│  ├─ OpenSearch
│  ├─ PostgreSQL
│  └─ pgvector
└─ Python Agent
```

### AWS (Future)
```
AWS Account
├─ Amazon OpenSearch Service
├─ RDS (PostgreSQL + pgvector)
├─ Lambda (Agent)
└─ API Gateway (HTTP)
```

### Kubernetes (Enterprise)
```
K8s Cluster
├─ OpenSearch StatefulSet
├─ PostgreSQL StatefulSet
├─ Agent Deployment
└─ Service/Ingress
```

---

## 💡 Pro Tips

**Tip 1: Re-rank Results**
```python
# Use a second LLM call to re-rank top 10 results
# Better quality but slower
```

**Tip 2: Query Expansion**
```python
# Expand "kids activities" → "kids, children, youth, activities, programs"
# Catch more relevant results
```

**Tip 3: Monitor Search Quality**
```python
# Log all queries to understand user behavior
# Adjust weights based on satisfaction metrics
```

**Tip 4: Use Metadata Filters**
```python
# Always filter by "must" clauses first (faster)
# Then search within filtered subset
```

**Tip 5: Version Your Embeddings**
```python
# Track which embedding model was used
# Re-embed when upgrading to newer models
```

---

## 📊 Current Dataset

**8 Cruise Options:**
- 7 in Spring (primary season)
- 1 in Summer
- Price range: $999 - $4,500
- All family-friendly with kids activities
- Caribbean, Mexico, Bermuda destinations

**To Add More Cruises:**
1. Edit `CRUISE_DATA` list in `ingest_cruise_data.py`
2. Run `python ingest_cruise_data.py`
3. Done! Available immediately in searches

---

## ✅ Success Checklist

Before considering setup complete:
- [ ] Docker containers running: `docker ps`
- [ ] OpenSearch index created: `curl localhost:9200/cruises`
- [ ] Cruises ingested: index count > 0
- [ ] Agent running: `python agent_opensearch.py`
- [ ] Query returns results: try example query
- [ ] Verify script passes: `python verify_setup.py`

---

## 🎓 Learn More

### OpenSearch
- [Official Docs](https://opensearch.org/docs/)
- [Vector Search](https://opensearch.org/docs/latest/search-plugins/neural-search/)
- [Hybrid Search](https://opensearch.org/docs/latest/search-plugins/searching-data/search/)

### Vector Search
- [HNSW Paper](https://arxiv.org/abs/1802.02413)
- [Vector Search Guide](https://www.pinecone.io/learn/vector-search/)

### RAG
- [AWS RAG Patterns](https://aws.amazon.com/blogs/machine-learning/design-patterns-for-generative-ai-in-aws/)
- [LangChain RAG](https://python.langchain.com/docs/use_cases/question_answering/)

### OpenAI
- [Embeddings](https://platform.openai.com/docs/guides/embeddings)
- [Models](https://platform.openai.com/docs/models)

---

## 🆘 Emergency Commands

```bash
# Everything broken? Start fresh:
docker-compose down -v      # Remove all data
docker-compose up -d        # Start fresh
python init_opensearch.py   # Recreate index
python ingest_cruise_data.py # Reload data
python agent_opensearch.py  # Run agent

# Check what's wrong:
python verify_setup.py      # Run diagnostics
docker logs opensearch-node # See OpenSearch logs
```

---

## 🎯 Next Actions

1. **Right Now**: Open [QUICKSTART.md](QUICKSTART.md)
2. **In 15 mins**: Complete setup steps 1-8
3. **Try Query**: "cruises in spring with kids friendly excursions"
4. **Explore**: Try different queries from "Example Queries" above
5. **Customize**: Modify weights, add more cruises, deploy!

---

**🚢 You're all set! Time to find the perfect family cruise! ⚓**

---

*Last Updated: January 2025 | Quick Reference v1.0*
