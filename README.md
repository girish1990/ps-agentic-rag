# Cruise Finder - AI-Powered RAG System

Complete full-stack application for finding family-friendly cruises using semantic search, hybrid matching, and OpenAI-powered recommendations.

## 🚀 Quick Start (5 Minutes)

### Prerequisites
✅ Node.js 18+ and npm  
✅ Python 3.8+  
✅ OpenAI API key  
✅ Docker (optional, for OpenSearch)  

---

## ⚡ Run Commands

### Terminal 1: Start the Backend API Server

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# Set your OpenAI API key
export OPENAI_API_KEY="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"

# Start the FastAPI server (port 5001)
python api_server.py
```

**Expected output:**
```
✅ Connected to OpenSearch
✅ Connected to OpenAI
🚀 Starting Cruise Recommendation API Server
📡 Listening on http://0.0.0.0:5001
INFO:     Uvicorn running on http://0.0.0.0:5001 (Press CTRL+C to quit)
```

### Terminal 2: Start the Frontend Application

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/CRUISE_FINDER_UI

# Install dependencies (first time only)
npm install

# Start the Next.js dev server (port 3000)
npm run dev
```

**Expected output:**
```
▲ Next.js 14.2.35
- Local:        http://localhost:3000
✓ Ready in 1245ms
✓ Compiled / in 1682ms (472 modules)
GET / 200 in 1804ms
```

### Terminal 3 (Optional): Start OpenSearch & PostgreSQL

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# Start containerized services
docker-compose up -d
```

**Check status:**
```bash
# OpenSearch at http://localhost:9200
curl http://localhost:9200/

# PostgreSQL at localhost:5433
psql -h localhost -p 5433 -U admin -d vectors_db
```

---

## 🌐 Access Points

| Service | URL | Port |
|---------|-----|------|
| **Frontend** | http://localhost:3000 | 3000 |
| **API Server** | http://localhost:5001 | 5001 |
| **API Docs** | http://localhost:5001/docs | 5001 |
| **OpenSearch** | http://localhost:9200 | 9200 |
| **PostgreSQL** | localhost:5433 | 5433 |

---

## 📊 System Architecture

```
┌────────────────────────────────────────────────────────┐
│          Next.js Frontend (React 18 + TypeScript)      │
│  Port 3000 - Beautiful UI with Tailwind CSS            │
│  ✨ Responsive Design • 🎨 Modern Styling             │
│  🔍 3 Search Modes • 💡 AI Recommendations            │
└─────────────────────────────┬──────────────────────────┘
                              │ HTTP/REST
                              ↓
┌────────────────────────────────────────────────────────┐
│          FastAPI Backend (Python)                      │
│  Port 5001 - RESTful API Server                        │
│  🔌 CORS Enabled • 📚 Auto Docs • ✅ Health Check     │
│                                                         │
│  Endpoints:                                            │
│  • GET  /search/keyword    - Semantic + BM25         │
│  • GET  /search/budget     - Price filtering          │
│  • GET  /search/season     - Seasonal search          │
│  • POST /recommend         - AI recommendations       │
│  • GET  /health            - Health check             │
└─────────────────────────────┬──────────────────────────┘
                              │ Python Clients
                              ↓
┌────────────────────────────────────────────────────────┐
│          Data & AI Layer                               │
│                                                         │
│  OpenSearch 2.11.1 (9200) - Hybrid Search             │
│  • BM25 full-text search (40%)                        │
│  • Vector semantic search with kNN (60%)              │
│  • 1536-dim embeddings (OpenAI)                       │
│                                                         │
│  PostgreSQL + pgvector (5433) - Backup Storage        │
│  • Vector backup • Metadata indexing                  │
│                                                         │
│  OpenAI APIs                                           │
│  • GPT-4o for recommendations                         │
│  • text-embedding-3-small for vectors                 │
└────────────────────────────────────────────────────────┘
```

---

## 🎯 Features

### Search Capabilities
- **Keyword Search**: Find cruises by destination, activity, or feature
- **Budget Search**: Filter by price range ($500-$5000+)
- **Seasonal Search**: Choose travel time (spring, summer, fall, winter)
- **Family-Friendly Filter**: Automatically prioritize kid-friendly options

### AI-Powered
- **Hybrid Search**: Combines keyword (BM25) + semantic (vector) matching
- **Smart Ranking**: Relevance scoring with cosine similarity
- **AI Recommendations**: GPT-4o generates personalized suggestions
- **Semantic Embeddings**: OpenAI text-embedding-3-small (1536-dim)

### User Experience
- **Beautiful UI**: Modern design with Tailwind CSS
- **Responsive Layout**: Mobile, tablet, desktop optimized
- **Real-time Results**: Instant search feedback
- **Copy to Clipboard**: Share cruise details easily
- **Expandable Details**: View full cruise information

---

## 📁 Project Structure

```
ps-agentic-rag/
├── CRUISE_FINDER_UI/              # Next.js Frontend
│   ├── src/
│   │   ├── app/
│   │   │   ├── page.tsx           # Main search interface
│   │   │   ├── layout.tsx         # Root layout
│   │   │   └── globals.css        # Tailwind styles
│   │   └── components/
│   │       ├── SearchForm.tsx     # Dynamic search form
│   │       ├── CruiseCard.tsx     # Individual cruise display
│   │       ├── CruiseResults.tsx  # Results grid
│   │       └── RecommendationPanel.tsx  # AI suggestions
│   ├── next.config.js             # API proxy config
│   ├── tailwind.config.ts         # Tailwind setup
│   └── package.json               # Frontend dependencies
│
├── cruise-recommendation/          # Python Backend
│   ├── api_server.py              # FastAPI server (5001)
│   ├── agent_*.py                 # RAG agents
│   ├── ingest.py                  # Data ingestion
│   ├── requirements.txt           # Python dependencies
│   ├── .env                       # API keys
│   └── docker-compose.yaml        # Container setup
│
└── README.md                       # This file
```

---

## 🔧 Configuration

### Environment Variables (`.env`)

```bash
# OpenAI
OPENAI_API_KEY=sk-proj-...

# OpenSearch
OPENSEARCH_HOST=localhost
OPENSEARCH_PORT=9200
OPENSEARCH_USER=admin
OPENSEARCH_PASSWORD=Admin@123
OPENSEARCH_USE_SSL=false

# PostgreSQL
POSTGRES_HOST=localhost
POSTGRES_PORT=5433
POSTGRES_USER=admin
POSTGRES_PASSWORD=password123
POSTGRES_DB=vectors_db
```

---

## 🧪 Testing

### Test the API

```bash
# Health check
curl http://localhost:5001/health

# Keyword search
curl "http://localhost:5001/search/keyword?query=Caribbean&kids_friendly=true"

# Budget search
curl "http://localhost:5001/search/budget?min_price=500&max_price=2000"

# Season search
curl "http://localhost:5001/search/season?season=summer&feature=snorkeling"
```

### Try the UI

1. Open http://localhost:3000
2. Try different search modes:
   - **Keywords**: "Caribbean", "family", "kids clubs"
   - **Budget**: $500-$1500, $2000-$5000
   - **Season**: Spring, Summer, Fall, Winter
3. Click "Get AI Tips" for OpenAI recommendations
4. Expand cruise details to see full information

---

## 📈 Performance

Benchmark comparison (5 test queries):

| Engine | Avg Time | Speed |
|--------|----------|-------|
| **OpenSearch Hybrid** | 528ms | ⚡ 1.47x faster |
| **pgvector Only** | 770ms | 🐢 Baseline |

**Conclusion**: Hybrid search (BM25 + Vector) significantly outperforms pure vector-only search.

---

## 🛠️ Tech Stack

**Frontend:**
- Next.js 14
- React 18
- TypeScript
- Tailwind CSS
- React Query (for data fetching)

**Backend:**
- FastAPI (Python)
- Uvicorn
- OpenSearch 2.11
- PostgreSQL + pgvector
- OpenAI APIs

**Infrastructure:**
- Docker & Docker Compose
- podman (optional)

---

## 📝 API Reference

### Search Endpoints

#### Keyword Search
```
GET /search/keyword?query=string&kids_friendly=bool&limit=int
```
Response:
```json
{
  "success": true,
  "results": [
    {
      "cruise_name": "Caribbean Explorer",
      "destination": "Caribbean",
      "price": 1500,
      "season": "spring",
      "kids_friendly": true,
      "kids_excursions": "Snorkeling, Beach volleyball",
      "onboard_activities": "...",
      "description": "..."
    }
  ]
}
```

#### Budget Search
```
GET /search/budget?min_price=num&max_price=num&destination=string&limit=int
```

#### Seasonal Search
```
GET /search/season?season=string&feature=string&limit=int
```

#### AI Recommendations
```
POST /recommend
Content-Type: application/json

{
  "search_results": [...]
}
```

---

## 🐛 Troubleshooting

### Port Already in Use
```bash
# Kill process on port 5001
lsof -i :5001 | awk 'NR!=1 {print $2}' | xargs kill -9

# Kill process on port 3000
lsof -i :3000 | awk 'NR!=1 {print $2}' | xargs kill -9
```

### OpenSearch Connection Error
```bash
# Check OpenSearch is running
curl http://localhost:9200/

# If not, start with docker-compose
cd cruise-recommendation && docker-compose up -d
```

### OpenAI API Error
```bash
# Verify API key is set
echo $OPENAI_API_KEY

# Re-export if needed
export OPENAI_API_KEY="sk-proj-..."
```

---

## 📚 Additional Resources

- [Next.js Documentation](https://nextjs.org/docs)
- [FastAPI Guide](https://fastapi.tiangolo.com/)
- [OpenSearch Docs](https://opensearch.org/docs/)
- [OpenAI API Reference](https://platform.openai.com/docs/api-reference)
- [Tailwind CSS](https://tailwindcss.com/docs)

---

## 📄 License

MIT License - See LICENSE file for details

---

## 👨‍💻 Author

Built with ❤️ for finding the perfect family cruise experience.

**Last Updated**: January 19, 2026
