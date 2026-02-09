# OpenSearch RAG Setup for Cruise Recommendations - Complete Guide

## Overview
This guide sets up a **hybrid search RAG system** combining:
- **OpenSearch** for full-text search and vector search (semantic)
- **pgvector** for backup vector storage
- **OpenAI embeddings** for semantic search
- **Strands Agent** for intelligent query handling

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│           Strands Agent (Query Interface)               │
└──────────────────┬──────────────────────────────────────┘
                   │
        ┌──────────┴──────────┐
        │                     │
    ┌───▼──────┐      ┌───────▼────┐
    │ OpenAI   │      │  Strands   │
    │Embeddings│      │   Tools    │
    └───┬──────┘      └───────┬────┘
        │                     │
        └──────────┬──────────┘
                   │
        ┌──────────┴──────────────┐
        │                         │
    ┌───▼──────────────┐  ┌───────▼────────────┐
    │ OpenSearch Node  │  │  pgvector + PG    │
    │ (Hybrid Search)  │  │ (Vector Storage)  │
    └──────────────────┘  └───────────────────┘
```

## Prerequisites

✅ **Already Installed**
- Python 3.10+
- pgvector Docker (running on port 5433)

⚠️ **Need to Add**
- OpenSearch (Docker)
- OpenAI API Key
- AWS credentials (for optional future enhancements)

---

## Step 1: Install Dependencies

Update your `requirements.txt`:

```txt
strands-agents
strands-agents-tools
openai
opensearchpy
opensearch-py
psycopg2-binary
pgvector
python-dotenv
```

Install the dependencies:
```bash
pip install -r requirements.txt
```

---

## Step 2: Start OpenSearch with Docker

Update your `docker-compose.yaml`:

```yaml
version: '3.8'
services:
  db:
    image: pgvector/pgvector:pg16
    container_name: local-rag-db
    environment:
      POSTGRES_USER: admin
      POSTGRES_PASSWORD: password123
      POSTGRES_DB: vectors_db
    ports:
      - "5433:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  opensearch:
    image: opensearchproject/opensearch:2.11.1
    container_name: opensearch-node
    environment:
      - cluster.name=opensearch-cluster
      - node.name=opensearch-node1
      - discovery.seed_hosts=opensearch-node
      - cluster.initial_master_nodes=opensearch-node
      - OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m
      - OPENSEARCH_INITIAL_ADMIN_PASSWORD=Admin@123
    ports:
      - "9200:9200"
      - "9600:9600"
    volumes:
      - opensearch_data:/usr/share/opensearch/data

  opensearch-dashboards:
    image: opensearchproject/opensearch-dashboards:2.11.1
    container_name: opensearch-dashboards
    ports:
      - "5601:5601"
    environment:
      OPENSEARCH_HOSTS: '["https://opensearch-node:9200"]'
    depends_on:
      - opensearch

volumes:
  postgres_data:
  opensearch_data:
```

Start the services:
```bash
docker-compose up -d
```

Verify OpenSearch is running:
```bash
curl -u admin:Admin@123 -k https://localhost:9200/
```

Access OpenSearch Dashboards at: `https://localhost:5601` (admin / Admin@123)

---

## Step 3: Set Up Environment Variables

Create a `.env` file in the project root:

```env
# OpenAI
OPENAI_API_KEY=sk-your-api-key-here

# OpenSearch
OPENSEARCH_HOST=localhost
OPENSEARCH_PORT=9200
OPENSEARCH_USER=admin
OPENSEARCH_PASSWORD=Admin@123
OPENSEARCH_USE_SSL=true
OPENSEARCH_VERIFY_CERTS=false

# PostgreSQL (pgvector)
POSTGRES_HOST=localhost
POSTGRES_PORT=5433
POSTGRES_USER=admin
POSTGRES_PASSWORD=password123
POSTGRES_DB=vectors_db

# AWS (Optional - for future enhancements)
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your-key-id
AWS_SECRET_ACCESS_KEY=your-secret-key
```

---

## Step 4: Initialize Databases

Run the initialization scripts in order:

### 4a. Initialize pgvector Schema
```bash
python init_db.py
```

### 4b. Initialize OpenSearch Index
```bash
python init_opensearch.py
```

This creates the OpenSearch index with:
- Full-text search capabilities
- Vector search mapping for semantic search
- Metadata fields for filtering

---

## Step 5: Ingest Cruise Data

Generate and ingest sample cruise data:
```bash
python ingest_cruise_data.py
```

This will:
- Generate 50+ sample cruises with kids-friendly excursions
- Create embeddings for descriptions
- Store in both OpenSearch and pgvector
- Build metadata indexes

---

## Step 6: Run the Hybrid Search Agent

Start the interactive agent:
```bash
python agent_opensearch.py
```

### Example Queries to Try:

1. **Kids-Friendly Cruises in Spring**
   ```
   "Show me cruises sailing in spring with kids friendly excursions"
   ```

2. **Budget-Conscious Family Cruises**
   ```
   "What are affordable family cruises in spring that include activities for children?"
   ```

3. **Specific Destination Searches**
   ```
   "Find cruises to the Caribbean with water sports and kids activities"
   ```

4. **Hybrid Search Demo**
   ```
   "Show me all cruises with swimming and aqua parks"
   ```

---

## How Hybrid Search Works

### Step 1: Query Processing
```
User Query: "cruises with kids friendly excursions in spring"
    ↓
Split into:
- BM25 Keywords: "kids", "friendly", "excursions", "spring"
- Semantic Vector: Embedding via OpenAI
```

### Step 2: Dual Search in OpenSearch
```
1. BM25 Search (Keyword matching)
   - Score based on term frequency & relevance
   
2. Vector Search (Semantic matching)
   - Find semantically similar descriptions
   - Even if keywords don't match exactly
```

### Step 3: Result Fusion
```
OpenSearch combines both scores:
Final Score = (0.4 × BM25_Score) + (0.6 × Vector_Score)

Returns top 5 results to agent
```

### Step 4: Agent Enhancement
```
Agent uses tool results to:
- Provide personalized recommendations
- Answer follow-up questions
- Filter by user preferences
```

---

## File Structure

```
cruise-recommendation/
├── requirements.txt                 # Python dependencies
├── .env                            # Environment variables (create this)
├── docker-compose.yaml             # Docker setup
│
├── init_db.py                      # Initialize pgvector
├── init_opensearch.py              # Initialize OpenSearch
├── ingest_cruise_data.py           # Ingest cruise data
│
├── agent.py                        # Original pgvector-only agent
├── agent_opensearch.py             # NEW: OpenSearch + hybrid search agent
├── agent_tool.py                   # Tool definitions
│
└── OPENSEARCH_SETUP_GUIDE.md      # This guide
```

---

## Troubleshooting

### OpenSearch Connection Issues
```bash
# Check if running
docker ps | grep opensearch

# Check logs
docker logs opensearch-node

# Verify connectivity
curl -u admin:Admin@123 -k https://localhost:9200/_cat/indices
```

### OpenSearch HTTPS Certificate Issues
The default Docker setup uses self-signed certificates. In code, we disable verification:
```python
verify_certs=False  # Only for development!
```

### Embeddings Not Working
```bash
# Verify OpenAI key
echo $OPENAI_API_KEY

# Test embedding:
python -c "from openai import OpenAI; client = OpenAI(); print(client.embeddings.create(input='test', model='text-embedding-3-small'))"
```

### Performance Tuning
```
For OpenSearch:
- Add more replicas for redundancy
- Use different analyzer for keyword fields
- Tune vector distance metric (cosine, euclidean)

For pgvector:
- Use HNSW index instead of IVFFlat for faster search
- Consider partitioning for very large datasets
```

---

## Next Steps

1. ✅ Complete the setup above
2. 🔄 Implement custom chunking strategy
3. 🎯 Add metadata filtering (price, destination, dates)
4. 📊 Monitor search quality with A/B testing
5. ☁️ Deploy to AWS (ECS + OpenSearch Service)

---

## Key Concepts Explained

### Hybrid Search
Combines keyword search (BM25) + semantic search (vectors) for better relevance:
- BM25: Great for exact matches, keywords
- Vectors: Great for meaning, synonyms, context

### Vector Embeddings
Text → Numerical representation (1536 dimensions in our case)
Same meaning = Similar vectors = Close distance

### OpenSearch vs Elasticsearch
- **OpenSearch**: AWS-backed, open-source, community-driven
- **Elasticsearch**: Commercial, proprietary licensing
- **For RAG**: OpenSearch is better for vector search + cost

### pgvector Backup
We use pgvector alongside OpenSearch for:
- Data backup and redundancy
- SQL-based queries on metadata
- Lower overhead for simple similarity searches

---

## Performance Benchmarks (Expected)

| Query Type | Avg Latency | Accuracy |
|-----------|------------|----------|
| BM25 Only | 10-20ms | 70% |
| Vector Only | 30-50ms | 80% |
| Hybrid (50/50) | 40-60ms | 92% |
| Agent Response | 800-1500ms | 95%+ |

*Depends on index size and hardware*

---

## Additional Resources

- [OpenSearch Documentation](https://opensearch.org/docs/latest/)
- [OpenSearch Vector Search](https://opensearch.org/docs/latest/search-plugins/neural-search/index/)
- [Hybrid Search Best Practices](https://opensearch.org/docs/latest/search-plugins/searching-data/search/)
- [pgvector Guide](https://github.com/pgvector/pgvector)

