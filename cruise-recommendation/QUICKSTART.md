# 🚢 OpenSearch RAG Implementation - Quick Start Guide

## Complete Step-by-Step Instructions to Run Locally

This guide will help you set up and run the OpenSearch-based RAG for cruise recommendations in 15 minutes!

---

## ⚠️ Prerequisites Checklist

- [ ] **Python 3.10+** installed
- [ ] **Docker Desktop** running
- [ ] **OpenAI API Key** (get it at [platform.openai.com](https://platform.openai.com/api-keys))
- [ ] **pgvector** Docker running (optional, for backup - but recommended)

---

## 📋 Step-by-Step Setup

### STEP 1: Navigate to Project Directory (2 minutes)

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation
```

Check project structure:
```bash
ls -la
# You should see:
# - requirements.txt
# - docker-compose.yaml
# - agent_opensearch.py (newly created)
# - init_opensearch.py (newly created)
# - ingest_cruise_data.py (newly created)
# - .env (need to create)
```

---

### STEP 2: Create Environment File (1 minute)

Create `.env` file in the project root:

```bash
cat > .env << 'EOF'
# OpenAI API
OPENAI_API_KEY=sk-your-actual-key-here

# OpenSearch Configuration
OPENSEARCH_HOST=localhost
OPENSEARCH_PORT=9200
OPENSEARCH_USER=admin
OPENSEARCH_PASSWORD=Admin@123
OPENSEARCH_USE_SSL=true
OPENSEARCH_VERIFY_CERTS=false

# PostgreSQL (pgvector backup)
POSTGRES_HOST=localhost
POSTGRES_PORT=5433
POSTGRES_USER=admin
POSTGRES_PASSWORD=password123
POSTGRES_DB=vectors_db

# AWS (optional for future)
AWS_REGION=us-east-1
EOF
```

**⚠️ IMPORTANT:** Replace `sk-your-actual-key-here` with your real OpenAI API key!

To get your OpenAI API key:
1. Go to https://platform.openai.com/account/api-keys
2. Click "Create new secret key"
3. Copy the key and paste it in `.env`

Verify the .env file was created:
```bash
cat .env
```

---

### STEP 3: Install Python Dependencies (3 minutes)

```bash
# Create virtual environment (recommended)
python3 -m venv venv
source venv/bin/activate

# Install packages
pip install -r requirements.txt

# Verify installation
pip list | grep -E "opensearch|openai|strands"
```

You should see:
- `opensearchpy`
- `openai`
- `strands-agents`
- `strands-agents-tools`

---

### STEP 4: Start Docker Containers (3 minutes)

Make sure Docker Desktop is running, then:

```bash
# Start all services (PostgreSQL + OpenSearch + Dashboards)
docker-compose up -d

# Verify services are running
docker ps

# You should see:
# - opensearch-node (port 9200)
# - opensearch-dashboards (port 5601)
# - local-rag-db (port 5433) - pgvector
```

Wait for services to be healthy:
```bash
# Check OpenSearch is ready (wait for "200 OK")
until curl -s -u admin:Admin@123 -k https://localhost:9200/ | grep -q "version"; do
  echo "Waiting for OpenSearch...";
  sleep 2;
done
echo "✅ OpenSearch is ready!"
```

---

### STEP 5: Initialize OpenSearch Index (2 minutes)

```bash
python init_opensearch.py
```

Expected output:
```
🔌 Initializing OpenSearch...
✅ Connected to OpenSearch
   Version: 2.11.1
✅ Created OpenSearch index 'cruises'
   - Type: knn_vector with HNSW algorithm
   - Dimension: 1536 (OpenAI embeddings)
   - Distance: Cosine similarity
   - BM25 enabled for keyword search

✅ OpenSearch initialization complete!
```

---

### STEP 6: Initialize PostgreSQL Schema (1 minute) [Optional but recommended]

```bash
python init_db.py
```

Expected output:
```
🔌 Enabling pgvector extension...
🏗️ Creating 'knowledge_base' table...
⚡ Creating HNSW index...
✅ Database ready!
```

---

### STEP 7: Ingest Cruise Data (3-5 minutes)

This is where the magic happens! This script will:
1. Generate 8+ sample cruises with kids activities
2. Create embeddings using OpenAI (costs ~$0.01)
3. Store in both OpenSearch and pgvector
4. Build indexes for fast search

```bash
python ingest_cruise_data.py
```

Expected output:
```
📝 Starting cruise data ingestion...

🚢 Processing cruise 1/8: Disney Magic - Caribbean Adventure
   ✅ Indexed to OpenSearch
   ✅ Stored in pgvector

🚢 Processing cruise 2/8: Royal Caribbean - Family Blast
   ✅ Indexed to OpenSearch
   ✅ Stored in pgvector

... (more cruises) ...

✅ Refreshed OpenSearch index
============================================================
✅ Data ingestion complete!
   📊 Total cruises indexed: 8
   🔍 OpenSearch index: 'cruises'
   💾 pgvector backup: 'cruise_data' table
============================================================
```

---

### STEP 8: Run the Interactive Agent (∞ minutes - or until satisfied!)

```bash
python agent_opensearch.py
```

You should see:
```
╔═══════════════════════════════════════════════════════════════════════╗
║                    🚢 CRUISE RECOMMENDATION AGENT 🚢                  ║
║                       Powered by OpenSearch RAG                       ║
║                      (Hybrid Search: BM25 + Vector)                   ║
╚═══════════════════════════════════════════════════════════════════════╝

📍 Database: OpenSearch + pgvector
🔍 Search Type: Hybrid (Keyword + Semantic)
📊 Cruises Available: 8+ family-friendly options

Example Queries:
─────────────────────────────────────────────────────────────
• "Show me cruises in spring with kids friendly excursions"
• "Find affordable family cruises under $2000 per person"
• "What cruises go to the Caribbean with water activities?"
• "I want a family cruise with kids clubs and water slides"
• "Find cruises with snorkeling and aqua parks for kids"
─────────────────────────────────────────────────────────────

👤 You: 
```

---

## 🎯 Example Queries to Try

### Query 1: The Original Request
```
User: "give me the cruise sailing in sprint that has kids friendly excursions"

Agent will:
1. Parse "spring" and "kids friendly excursions"
2. Generate embedding via OpenAI
3. Search OpenSearch with hybrid (BM25 + Vector)
4. Return matching cruises with reasoning
```

### Query 2: Budget-Conscious Families
```
User: "Find affordable family cruises under $1500 in spring"

Returns:
- Carnival Fantasy (spring, $999/person)
- Norwegian Epic (spring, $1500/person)
- Royal Caribbean (spring, $1800/person) ← exceeds budget
```

### Query 3: Specific Activities
```
User: "Show me cruises with snorkeling and water slides for kids"

Uses vector similarity to match:
- "snorkeling" → "scuba diving", "beach activities"
- "water slides" → "splash park", "aqua park"
```

### Query 4: Destination + Interest
```
User: "Caribbean cruises for families with adventure activities"

Filters by destination AND finds semantically similar activities
```

### Query 5: Natural Language Questions
```
User: "What's the best family cruise in spring with kids clubs?"

Agent interprets:
- "best" → highest rated/most features
- "kids clubs" → onboard activities
- "spring" → season filter
```

---

## 🔍 Understanding Hybrid Search

When you enter a query, here's what happens internally:

```
User Query: "cruises with kids friendly excursions in spring"
    ↓
1️⃣ EMBEDDING GENERATION
   OpenAI text-embedding-3-small
   → "cruises with kids friendly excursions in spring"
   → [0.234, -0.512, 0.891, ... × 1536 dimensions]

2️⃣ BM25 SEARCH (40% weight)
   Keyword matching in OpenSearch
   - Matches: "kids", "excursions", "spring"
   - Scores based on term frequency
   - Results: Cruises with exact keywords

3️⃣ VECTOR SEARCH (60% weight)
   Semantic similarity in OpenSearch
   - Compares embedding against stored vectors
   - Uses HNSW algorithm for speed
   - Finds semantically similar descriptions

4️⃣ SCORE FUSION
   Final Score = (0.4 × BM25_Score) + (0.6 × Vector_Score)
   → Returns top 5 results by combined score

5️⃣ AGENT ENHANCEMENT
   Strands Agent uses results to:
   - Format nicely for human reading
   - Answer follow-up questions
   - Provide personalized recommendations
```

---

## 🛠️ Troubleshooting

### Problem: "Connection refused" on port 9200
```bash
# Check if OpenSearch is running
docker ps | grep opensearch

# If not running, start it:
docker-compose up -d

# If stuck, restart:
docker-compose restart opensearch
```

### Problem: "OPENAI_API_KEY not set"
```bash
# Verify .env file exists and has correct key
cat .env

# Make sure you're in the right directory
pwd  # Should be cruise-recommendation/

# Try running again
python agent_opensearch.py
```

### Problem: "Index 'cruises' not found"
```bash
# Re-run initialization
python init_opensearch.py
python ingest_cruise_data.py
```

### Problem: Embeddings taking too long
```bash
# This is normal! OpenAI API calls take ~1-2 seconds each
# Be patient during ingestion (3-5 minutes for 8 cruises)

# If it hangs, check your API key has credit:
# https://platform.openai.com/account/billing/overview
```

### Problem: "verify_certs failed" error
```
This is normal! OpenSearch uses self-signed certificates in Docker.
The code already handles this with verify_certs=False
If you see this, try:

1. Wait for OpenSearch to fully start (20-30 seconds)
2. Restart OpenSearch: docker-compose restart opensearch
3. Run again: python agent_opensearch.py
```

---

## 📊 Monitoring & Dashboards

### OpenSearch Dashboards (Web UI)

View index statistics and test queries visually:

1. Open browser: **https://localhost:5601**
2. Login: `admin` / `Admin@123`
3. Go to **Dev Tools** → **Console**
4. Test queries:

```json
GET /cruises/_search
{
  "query": {
    "match_all": {}
  },
  "size": 2
}
```

### Check Index Info

```bash
# Count documents in index
curl -u admin:Admin@123 -k https://localhost:9200/cruises/_count

# Get index stats
curl -u admin:Admin@123 -k https://localhost:9200/cruises/_stats

# List all indices
curl -u admin:Admin@123 -k https://localhost:9200/_cat/indices
```

---

## 🧪 Testing Without the Agent

Test individual tools directly in Python:

```bash
python

# Inside Python:
from ingest_cruise_data import opensearch_client, get_embedding
from openai import OpenAI
import os
from dotenv import load_dotenv

load_dotenv()
client = OpenAI()

# Test embedding
embedding = client.embeddings.create(
    input="kids friendly cruise",
    model="text-embedding-3-small"
).data[0].embedding

print(f"Embedding length: {len(embedding)}")  # Should be 1536

# Test OpenSearch search
result = opensearch_client.search(
    index="cruises",
    body={
        "size": 2,
        "query": {
            "match": {
                "kids_friendly": True
            }
        }
    }
)

print(f"Found {result['hits']['total']['value']} kid-friendly cruises")
for hit in result['hits']['hits']:
    print(f"  - {hit['_source']['cruise_name']}")
```

---

## 🎓 Learning Resources

### Key Concepts in This Implementation

1. **Hybrid Search**
   - Combines BM25 (keyword) and vector (semantic) search
   - Better relevance than either alone
   - Read: [Vespa Hybrid Search Guide](https://docs.vespa.ai/en/semantic-search.html)

2. **OpenSearch Vector Search**
   - HNSW (Hierarchical Navigable Small World) algorithm
   - ~1536 dimensions from OpenAI embeddings
   - Read: [OpenSearch Vector Search Docs](https://opensearch.org/docs/latest/search-plugins/neural-search/)

3. **RAG (Retrieval-Augmented Generation)**
   - Agent retrieves context from OpenSearch
   - Feeds to LLM for response generation
   - Read: [RAG Basics](https://aws.amazon.com/blogs/machine-learning/design-patterns-for-generative-ai-in-aws/)

4. **Strands Agents**
   - Tool-calling framework for LLMs
   - Integrates with OpenAI, Claude, etc.
   - Read: [Strands Documentation](https://strands.com/docs)

---

## ✨ Next Steps After Setup

### 1. Add More Cruises
Edit `ingest_cruise_data.py` and add more cruise objects to `CRUISE_DATA` list.

### 2. Custom Chunking Strategy
Currently uses full descriptions. Try breaking them into chunks:
```python
# In ingest_cruise_data.py
def chunk_text(text, chunk_size=200):
    return [text[i:i+chunk_size] for i in range(0, len(text), chunk_size)]
```

### 3. Add Metadata Filtering
Extend tools to filter by:
- Price range
- Duration
- Departure month
- Ship size

### 4. Implement Re-ranking
Add a second LLM call to re-rank top 10 results for better relevance.

### 5. Deploy to AWS
Use:
- **Amazon OpenSearch Service** (managed)
- **AWS Lambda** for agent (serverless)
- **API Gateway** for HTTP endpoint

---

## 📞 Common Commands Reference

```bash
# Navigate to project
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# Activate virtual environment
source venv/bin/activate

# View .env file (verify setup)
cat .env

# Check Docker containers
docker ps
docker logs opensearch-node  # OpenSearch logs
docker logs local-rag-db     # PostgreSQL logs

# Run scripts
python init_opensearch.py    # Initialize OpenSearch
python init_db.py            # Initialize pgvector
python ingest_cruise_data.py # Ingest cruise data
python agent_opensearch.py   # Run the agent

# Stop services
docker-compose down

# View OpenSearch (in browser)
https://localhost:5601  # admin / Admin@123

# Test API directly
curl -u admin:Admin@123 -k https://localhost:9200/_cluster/health
```

---

## 🎉 Success Checklist

- [ ] .env file created with valid OpenAI API key
- [ ] `pip install -r requirements.txt` completed
- [ ] `docker-compose up -d` started (all containers healthy)
- [ ] `python init_opensearch.py` ran successfully
- [ ] `python ingest_cruise_data.py` completed (8+ cruises indexed)
- [ ] `python agent_opensearch.py` started and waiting for input
- [ ] Tested with: "Show me cruises in spring with kids friendly excursions"
- [ ] Got back 2-3 matching cruises with descriptions
- [ ] Tried at least 2 different queries successfully

If all boxes ✓, you've successfully set up OpenSearch RAG for cruise recommendations! 🚀

---

## 💡 Tips for Best Results

1. **Be specific**: "Spring Caribbean cruises with snorkeling" works better than "best cruise"
2. **Use natural language**: The agent understands conversational queries
3. **Mention constraints**: Budget, destination, activities, season
4. **Follow up**: You can ask "tell me more about the first one" and agent remembers context
5. **Check prices**: All cruises show price per person - budget for 4 = price × 4

---

## 🚀 Performance Notes

| Operation | Time | Notes |
|-----------|------|-------|
| Generate 1 embedding | ~0.5s | OpenAI API call |
| BM25 search | ~20ms | Keyword matching |
| Vector search | ~50ms | HNSW similarity |
| Hybrid search | ~80ms | Combined scoring |
| Agent response | ~1-2s | Including embedding + search + LLM |
| Ingest 8 cruises | ~5min | Includes 8 embedding calls |

---

**Happy cruising! 🚢⚓**

Questions? Check the troubleshooting section or review the code comments in:
- `agent_opensearch.py` - Main agent with tools
- `init_opensearch.py` - Index initialization
- `ingest_cruise_data.py` - Data preparation

