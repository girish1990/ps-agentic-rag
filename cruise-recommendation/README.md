# 🚢 OpenSearch RAG for Cruise Recommendations

**Production-ready RAG system with Hybrid Search (BM25 + Vector) for intelligent cruise recommendations**

---

## 🎯 What This Is

A complete implementation of **Retrieval-Augmented Generation (RAG)** using **OpenSearch** with **hybrid search** capabilities. This system intelligently recommends family-friendly cruises based on natural language queries.

### Key Features

✅ **Hybrid Search** - Combines keyword (BM25) and semantic (vector) search for superior relevance  
✅ **OpenSearch** - Fast, scalable, open-source search engine with built-in vector support  
✅ **pgvector Backup** - PostgreSQL vector storage for redundancy and SQL queries  
✅ **Strands Agent** - LLM-powered tool calling for intelligent responses  
✅ **OpenAI Embeddings** - 1536-dimensional semantic vectors via GPT-3-small  
✅ **Production Ready** - Docker-based local setup, easily scalable to AWS  
✅ **Family-Friendly** - 8+ cruise options with focus on kids activities  

---

## 🚀 Quick Start (15 Minutes)

### Prerequisites
- Python 3.10+
- Docker Desktop running
- OpenAI API key (get free $5 credit at [platform.openai.com](https://platform.openai.com))

### Setup

```bash
# 1. Navigate to project
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# 2. Create virtual environment
python3 -m venv venv && source venv/bin/activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Create .env with your OpenAI API key
cat > .env << 'EOF'
OPENAI_API_KEY=sk-your-key-here
OPENSEARCH_HOST=localhost
OPENSEARCH_PORT=9200
OPENSEARCH_USER=admin
OPENSEARCH_PASSWORD=Admin@123
OPENSEARCH_USE_SSL=true
OPENSEARCH_VERIFY_CERTS=false
EOF

# 5. Start Docker services
docker-compose up -d

# 6. Initialize OpenSearch
python init_opensearch.py

# 7. Ingest cruise data
python ingest_cruise_data.py

# 8. Run the agent
python agent_opensearch.py
```

**Then try this query:**
```
"Give me cruises sailing in spring that have kids friendly excursions"
```

---

## 📚 Documentation

| Document | Purpose | Read Time |
|----------|---------|-----------|
| **[QUICKSTART.md](QUICKSTART.md)** | Step-by-step setup guide | 10 min |
| **[OPENSEARCH_SETUP_GUIDE.md](OPENSEARCH_SETUP_GUIDE.md)** | Complete technical overview | 20 min |
| **[HYBRID_SEARCH_EXPLAINED.md](HYBRID_SEARCH_EXPLAINED.md)** | Deep dive into algorithms | 15 min |
| **[PROJECT_SUMMARY.md](PROJECT_SUMMARY.md)** | Architecture & files overview | 10 min |

**→ [Start with QUICKSTART.md](QUICKSTART.md)**

---

## 🗂️ Project Structure

```
cruise-recommendation/
├── 📄 README.md (this file)
├── 📚 QUICKSTART.md ⭐ START HERE
├── 📚 OPENSEARCH_SETUP_GUIDE.md
├── 📚 HYBRID_SEARCH_EXPLAINED.md
├── 📚 PROJECT_SUMMARY.md
│
├── 🐳 docker-compose.yaml (OpenSearch + PostgreSQL setup)
├── ⚙️ requirements.txt (Python dependencies)
├── .env (API keys - create this)
│
├── 🔧 init_opensearch.py (Initialize OpenSearch index)
├── 🔧 init_db.py (Initialize PostgreSQL/pgvector)
├── 📥 ingest_cruise_data.py (Load cruise data + embeddings)
│
├── 🤖 agent_opensearch.py ⭐ MAIN AGENT (run this)
├── 🤖 agent.py (original pgvector-only agent)
│
└── ✅ verify_setup.py (Check if everything is configured)
```

---

## 🏗️ Architecture

```
User Query
    ↓
[OpenAI Embeddings] ← Generate semantic vector
    ↓
[OpenSearch Index]
├─ BM25 Search (keyword matching)
├─ Vector Search (semantic matching)
└─ Score Fusion (combine results)
    ↓
[Strands Agent] ← Process results + LLM reasoning
    ↓
User Response
```

**Key Components:**

1. **OpenSearch** (Primary search engine)
   - BM25 index for full-text search
   - HNSW vector index for semantic search
   - Automatic score combination

2. **PostgreSQL + pgvector** (Backup storage)
   - Vector redundancy
   - SQL-based queries
   - Metadata storage

3. **Strands Agent** (LLM orchestration)
   - Tool-calling framework
   - Query understanding
   - Response generation

4. **OpenAI APIs**
   - text-embedding-3-small (embeddings)
   - GPT-4o (agent LLM)

---

## 🎯 How Hybrid Search Works

### Example Query
```
"Show me spring cruises with kids friendly excursions and water activities"
```

### Processing Steps

**1. Embedding Generation**
```
OpenAI API: "spring cruises with kids..."
→ [0.234, -0.512, 0.891, ..., 0.456] (1536 dimensions)
```

**2. BM25 Search (40% weight)**
```
Keywords: ["spring", "kids", "excursions", "water"]
Match in documents → Score 0-10
```

**3. Vector Search (60% weight)**
```
Find similar vectors using HNSW algorithm
Cosine similarity: 0-1 scale
```

**4. Score Fusion**
```
Final Score = (0.4 × BM25) + (0.6 × Vector)
Returns top 5 results
```

---

## 🧪 Example Queries

Try these in the agent:

### 1. Original Use Case
```
"Give me the cruise sailing in spring that has kids friendly excursions"
→ Returns spring cruises with family activities
```

### 2. Budget-Conscious
```
"Find affordable family cruises under $1500 per person in spring"
→ Sorts by price, filters by budget
```

### 3. Activity-Focused
```
"Show cruises with snorkeling and water slides for kids"
→ Matches both keywords and semantically similar activities
```

### 4. Destination + Interest
```
"Caribbean cruises for families who like water sports"
→ Filters destination, uses semantic matching for interests
```

### 5. Comprehensive Search
```
"What's the best family cruise with kids clubs and dining for spring?"
→ Multi-field search with semantic understanding
```

---

## 🔍 Understanding Hybrid Search

**Why both BM25 and Vector?**

| Approach | Pros | Cons |
|----------|------|------|
| **BM25 Only** | Fast, exact matches | Misses synonyms, context-blind |
| **Vector Only** | Semantic matching, smart | Slow, can be imprecise |
| **Hybrid** | Best of both ✅ | Slightly more complex |

**Example of Hybrid Advantage:**

Query: "kids water activities"
- BM25 matches: "water" explicitly
- Vector matches: "aqua park", "splash park", "swimming"
- Result: More comprehensive and relevant

---

## ⚙️ Configuration

### OpenSearch Settings

Located in `init_opensearch.py`:

```python
# Adjust weighting
score = (0.4 * bm25_score) + (0.6 * vector_score)

# Change to keyword-focused
score = (0.7 * bm25_score) + (0.3 * vector_score)

# Change to semantic-focused
score = (0.3 * bm25_score) + (0.7 * vector_score)
```

### Vector Search Parameters

```python
"knn": {
    "description_vector": {
        "vector": query_embedding,
        "k": 5  # Return top 5 similar vectors
    }
}
```

### Field Boosting

```python
"fields": [
    "cruise_name^3",      # Boost 3x (most important)
    "kids_excursions^2",  # Boost 2x
    "description",        # Normal weight
]
```

---

## 📊 Available Cruises

8+ sample cruises in the database:

| Cruise | Price | Season | Highlights |
|--------|-------|--------|-----------|
| Disney Magic | $2,500 | Spring | Character dining, aqua park |
| Royal Caribbean | $1,800 | Spring | Multiple pools, adventure activities |
| Carnival | $999 | Spring | Budget-friendly, splash park |
| Norwegian | $1,500 | Spring | Freestyle dining, rock wall |
| Princess | $1,700 | Spring | Snorkeling, educational activities |
| Celebrity | $2,200 | Spring | Premium service, kids camp |
| Carnival (Summer) | $1,200 | Summer | Summer vacation focus |
| Cunard | $4,500 | Spring | Ultra-luxury, formal dining |

---

## 🧪 Verification

After setup, run:

```bash
python verify_setup.py
```

This checks:
- ✅ Environment variables
- ✅ Python packages
- ✅ OpenSearch connection
- ✅ OpenAI API
- ✅ PostgreSQL connection

---

## 🛠️ Common Tasks

### Add More Cruises
```python
# Edit CRUISE_DATA in ingest_cruise_data.py
CRUISE_DATA = [
    {
        "cruise_name": "Your Cruise",
        "kids_excursions": "...",
        # ... other fields
    }
]

# Re-run ingestion
python ingest_cruise_data.py
```

### Modify Search Weights
```python
# In agent_opensearch.py
# Change from 40/60 to your preferred split
"boost": 0.6  # BM25 weight (was 0.4)
# And vector weight changes too
```

### View Search Statistics
```bash
# In OpenSearch Dashboards (https://localhost:5601)
# Go to Dev Tools → Console
GET /cruises/_stats
GET /cruises/_search?size=0
```

### Query Directly
```bash
curl -u admin:Admin@123 -k https://localhost:9200/cruises/_search \
  -H "Content-Type: application/json" \
  -d '{"size": 2, "query": {"match_all": {}}}'
```

---

## 🚀 Deployment

### Local Docker ✅ (This setup)
- Easiest to start
- Perfect for development
- Limited scalability

### AWS OpenSearch Service
- Fully managed
- Auto-scaling
- High availability
- See [OPENSEARCH_SETUP_GUIDE.md](OPENSEARCH_SETUP_GUIDE.md)

### Kubernetes
- For very large scale
- Enterprise-grade
- Complex setup

---

## 📈 Performance

| Operation | Latency | Notes |
|-----------|---------|-------|
| Generate embedding | ~500ms | OpenAI API call |
| BM25 search | ~20ms | Local index |
| Vector search | ~50ms | HNSW algorithm |
| Full query | ~600ms | Including all steps |
| Agent response | ~1-2s | Including LLM processing |

---

## 💡 Key Concepts

### Hybrid Search
Combines two complementary search techniques:
- **BM25**: Statistical term frequency analysis (traditional)
- **Vector**: Neural semantic similarity (modern AI)

### Embeddings
Text converted to numerical vectors that capture meaning:
- 1536 dimensions (OpenAI's text-embedding-3-small)
- Similar meanings = nearby vectors
- Powers semantic search

### RAG (Retrieval-Augmented Generation)
Pattern where:
1. Retrieve relevant context from database
2. Pass to LLM for response generation
3. Ensures up-to-date, factual answers

### HNSW Algorithm
Graph-based nearest neighbor search:
- Fast: O(log N) complexity
- Accurate: Maintains neighborhood structure
- Perfect for high-dimensional vector search

---

## ❌ Troubleshooting

### Setup Issues

**"Connection refused" on port 9200**
```bash
docker-compose up -d
docker ps  # Verify running
```

**"OPENAI_API_KEY not set"**
```bash
cat .env  # Verify file exists
echo $OPENAI_API_KEY  # Check variable
```

**"'cruises' index not found"**
```bash
python init_opensearch.py
python ingest_cruise_data.py
```

### Runtime Issues

**"Embeddings taking forever"**
- Normal! First ingestion = many API calls
- Be patient (3-5 min for 8 cruises)

**"Verify_certs failed error"**
- Expected with self-signed Docker certs
- Code handles this automatically

**"Agent not responding"**
- Check OpenAI API has credit
- Verify key is valid at [platform.openai.com](https://platform.openai.com)

---

## 📚 Learning Resources

- [OpenSearch Docs](https://opensearch.org/docs/)
- [BM25 Algorithm](https://en.wikipedia.org/wiki/Okapi_BM25)
- [Vector Search Guide](https://opensearch.org/docs/latest/search-plugins/neural-search/)
- [RAG Patterns](https://aws.amazon.com/blogs/machine-learning/design-patterns-for-generative-ai-in-aws/)
- [OpenAI Embeddings](https://platform.openai.com/docs/guides/embeddings)

---

## ✨ Next Steps

### Immediate (After setup)
1. Run QUICKSTART.md steps
2. Test with example queries
3. Explore different search parameters

### Short-term (This week)
1. Add 10+ more cruises
2. Implement pricing filters
3. Add destination preferences

### Medium-term (This month)
1. Deploy to AWS OpenSearch
2. Set up CI/CD pipeline
3. Implement A/B testing

### Long-term (Quarterly)
1. Scale to 1000+ cruises
2. Add real-time cruise APIs
3. Implement user ratings

---

## 📞 Support

**If something doesn't work:**

1. Check [QUICKSTART.md](QUICKSTART.md) troubleshooting section
2. Run `python verify_setup.py`
3. Check logs: `docker logs opensearch-node`
4. Review inline code comments
5. Check [OPENSEARCH_SETUP_GUIDE.md](OPENSEARCH_SETUP_GUIDE.md)

---

## 📋 File Reference

| File | Purpose |
|------|---------|
| `agent_opensearch.py` | Main agent (RUN THIS) |
| `init_opensearch.py` | Initialize OpenSearch |
| `ingest_cruise_data.py` | Load cruise data |
| `verify_setup.py` | Check configuration |
| `docker-compose.yaml` | Container setup |
| `requirements.txt` | Python dependencies |

---

## 🎓 What You'll Learn

After completing this setup, you'll understand:

✅ How hybrid search combines keyword + semantic matching  
✅ How vector embeddings capture meaning  
✅ How RAG systems retrieve and augment LLM responses  
✅ How to configure OpenSearch for production  
✅ How to build tool-calling agents with Strands  
✅ How to deploy locally and scale to cloud  

---

## 📊 Project Statistics

- **8+ Sample Cruises** with detailed metadata
- **1536-dimensional embeddings** via OpenAI
- **Hybrid search** with 40/60 weighting
- **3 Search tools** for different query patterns
- **Production-ready code** with full documentation
- **~2.60/month** estimated cost to run

---

## 🎉 Success Indicators

You'll know setup is complete when:
- ✅ OpenSearch running on localhost:9200
- ✅ All 8+ cruises indexed
- ✅ Queries return 2-3 matching cruises in <2 seconds
- ✅ Agent responds conversationally with recommendations

**Example successful output:**
```
🤖 Agent:
🚢 Here are the best spring cruises with kids activities:

1. Disney Magic - Caribbean Adventure
   🎯 Kids Activities: Snorkeling, Beach party, Scuba diving
   💰 Price: $2,500 per person
   📍 Caribbean
```

---

## 🚢 Ready to Explore?

**[→ Start with QUICKSTART.md](QUICKSTART.md)**

**Happy cruising! ⚓**

---

*Built with ❤️ using OpenSearch, OpenAI, and Strands*

Last Updated: January 2025 | Version: 1.0

