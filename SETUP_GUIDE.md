# Complete Setup Guide: Cruise Finder Full-Stack Application

This guide walks you through setting up and running the complete RAG cruise recommendation system with the Next.js UI.

## Prerequisites

- Node.js 18+ (with npm)
- Python 3.8+
- Podman (or Docker)
- OpenSearch running on localhost:9200
- PostgreSQL running on localhost:5432

## Step-by-Step Setup

### Phase 1: Verify Backend Services

```bash
# Check OpenSearch is running
podman ps | grep opensearch

# Expected output:
# CONTAINER ID  IMAGE    STATUS      PORTS
# [id]          opensearch:2.11.1  Up  0.0.0.0:9200

# Check PostgreSQL is running
podman ps | grep postgres

# Expected output:
# CONTAINER ID  IMAGE    STATUS      PORTS
# [id]          postgres:16  Up  0.0.0.0:5432

# If not running, start them:
cd cruise-recommendation
docker-compose up -d opensearch postgres
```

### Phase 2: Set Up Python Backend

```bash
# 1. Navigate to cruise-recommendation directory
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# 2. Install Python dependencies
pip install fastapi uvicorn opensearch-py openai

# Or use requirements.txt if available
pip install -r requirements.txt

# Add FastAPI/Uvicorn if not already there
pip install fastapi uvicorn

# 3. Verify data is ingested
python ingest_cruise_data.py

# Expected: "✅ Data ingestion complete!"

# 4. Test API server startup
python api_server.py

# Expected output:
# 🚀 Starting Cruise Recommendation API Server
# 📡 Listening on http://0.0.0.0:5000
# 📚 API Docs available at http://localhost:5000/docs
# ✅ Connected to OpenSearch
# ✅ Connected to OpenAI

# 5. Test API health endpoint (in another terminal)
curl http://localhost:5000/health

# Expected: {"status":"healthy","opensearch":"connected","openai":"connected"}

# Keep the API server running! (Ctrl+C to stop later)
```

### Phase 3: Set Up Next.js Frontend

```bash
# 1. Navigate to cruise-finder-ui directory
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/CRUISE_FINDER_UI

# 2. Install Node dependencies
npm install

# Expected: "up to date in X seconds"

# 3. Start the development server
npm run dev

# Expected output:
# ▲ Next.js 14.0.0
# - Local:        http://localhost:3000
# - Environments: .env.local
# ✓ Ready in 1234ms

# Keep running! (Ctrl+C to stop later)
```

### Phase 4: Test the Application

Open browser to [http://localhost:3000](http://localhost:3000)

#### Test Case 1: Keyword Search
1. Keep default "🔍 Keywords" tab selected
2. Click in "What are you looking for?" field
3. Type: "spring cruises with kids friendly excursions"
4. Ensure "Family-Friendly Cruises Only" is checked
5. Click "🔍 Search Cruises"
6. Should see 5-8 cruise results

#### Test Case 2: Budget Search
1. Click "💰 Budget" tab
2. Set Min: $500, Max: $2000
3. Leave destination empty
4. Click "🔍 Search Cruises"
5. Should see cruises sorted by price

#### Test Case 3: Seasonal Search
1. Click "🌤️ Season" tab
2. Select "☀️ Summer" from dropdown
3. Click "🔍 Search Cruises"
4. Should see summer cruises

#### Test Case 4: AI Recommendations
1. After any search returns results
2. Click "Get AI Recommendation" button
3. Should see personalized recommendation from GPT-4o

## Architecture Overview

### Frontend (Next.js 14)
```
Port 3000 (http://localhost:3000)
├── Components
│   ├── SearchForm (Keyword/Budget/Season inputs)
│   ├── CruiseCard (Individual cruise display)
│   ├── CruiseResults (Grid layout)
│   └── RecommendationPanel (AI suggestions)
└── API Routes
    └── Proxy to http://localhost:5000
```

### Backend (FastAPI)
```
Port 5000 (http://localhost:5000)
├── GET  /api/search/keyword
├── GET  /api/search/budget
├── GET  /api/search/season
├── GET  /api/cruise/{name}
└── POST /api/recommend
```

### Search Engine (OpenSearch)
```
Port 9200 (http://localhost:9200)
├── Hybrid Search (BM25 + Vector)
│   ├── BM25: Keyword matching (40% weight)
│   └── Vector: Semantic search (60% weight)
└── Embedded: OpenAI text-embedding-3-small (1536d)
```

## Verification Checklist

- [ ] OpenSearch running: `curl -u admin:admin http://localhost:9200/_cluster/health`
- [ ] PostgreSQL running: `psql -h localhost -U postgres -c "SELECT version();"`
- [ ] Backend API running: `curl http://localhost:5000/health`
- [ ] Frontend running: `curl http://localhost:3000`
- [ ] Sample cruises indexed: `curl -s -u admin:admin http://localhost:9200/cruises/_count | jq`
  - Expected: `"count": 8`

## Troubleshooting

### Issue: "Cannot GET /api/search/keyword"

**Cause**: Backend API not running or not properly configured

**Fix**:
```bash
# 1. Check if API is running
curl http://localhost:5000/health

# 2. If not running, start it
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation
python api_server.py

# 3. Check CORS headers
curl -I http://localhost:5000/api/search/keyword?query=test
```

### Issue: "No results found" on first search

**Cause**: Cruise data not indexed to OpenSearch

**Fix**:
```bash
# Re-ingest the data
cd cruise-recommendation
python ingest_cruise_data.py

# Verify indexing
curl -s -u admin:admin http://localhost:9200/cruises/_doc/_count | jq '.count'
# Should return: 8
```

### Issue: "Connection timeout" in browser

**Cause**: Frontend trying to call backend but API isn't responding

**Fix**:
```bash
# Check if all services are running
podman ps
ps aux | grep "python api_server"
ps aux | grep "next dev"

# Restart API server in isolation
cd cruise-recommendation
python api_server.py
# Keep this running, open new terminal
```

### Issue: "ENOENT: no such file or directory"

**Cause**: Missing files or wrong directory

**Fix**:
```bash
# Verify structure
ls -la /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/CRUISE_FINDER_UI/
# Should have: package.json, src/, next.config.ts, tsconfig.json

# If missing, recreate:
npm init -y
npm install next react react-dom tailwindcss
```

## Next Development Steps

After verifying everything works:

### 1. Add More Search Filters
- Destination filter
- Activity/Feature filters
- Price range slider
- Rating filters

### 2. Implement Bookmarks
- Save favorite cruises
- Local storage persistence
- Cloud sync with database

### 3. Build Comparison Feature
- Side-by-side cruise comparison
- Score calculation
- Visual charts

### 4. Add Reviews & Ratings
- User review submission
- 5-star rating system
- Review filtering

### 5. Booking Integration
- Connect to cruise booking APIs
- Real-time availability
- Price tracking

## Performance Tuning

### Frontend Optimization
```bash
# Generate Lighthouse report
npm run build
npm audit

# Optimize bundle
npm run analyze  # if analyzed installed
```

### Backend Optimization
```python
# In api_server.py
from fastapi_cache2 import FastAPICache2
from fastapi_cache2.backends.redis import RedisBackend

# Add caching for search results
@app.get("/api/search/keyword")
@cached(namespace="search", expire=300)  # 5 min cache
async def search_by_keyword(...):
    ...
```

### OpenSearch Tuning
```bash
# Adjust refresh interval for less frequent indexing
curl -X PUT -u admin:admin http://localhost:9200/cruises/_settings \
  -H "Content-Type: application/json" \
  -d '{
    "settings": {
      "index": {
        "refresh_interval": "30s"  # was "1s"
      }
    }
  }'
```

## Production Deployment

### AWS Deployment (ECS + ELB)

```bash
# 1. Build Docker image
docker build -t cruise-finder-ui:latest .

# 2. Push to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin 123456789.dkr.ecr.us-east-1.amazonaws.com

docker tag cruise-finder-ui:latest 123456789.dkr.ecr.us-east-1.amazonaws.com/cruise-finder:latest
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/cruise-finder:latest

# 3. Deploy with Terraform (recommended)
cd terraform/
terraform init
terraform apply
```

### Vercel Deployment (Easiest)

```bash
# 1. Connect GitHub repo
# 2. Link to Vercel in dashboard
# 3. Add environment variables:
#    - NEXT_PUBLIC_API_URL=https://api.yourdomain.com
# 4. Auto-deploys on push

npm run build
npm run start
```

## Monitoring & Logging

### Frontend Logs
```bash
# Check browser console for errors
# F12 -> Console tab

# Server-side logs
# Check terminal where "npm run dev" is running
```

### Backend Logs
```bash
# Real-time logs
python api_server.py  # Shows logs in terminal

# Or save to file
python api_server.py > api.log 2>&1 &
tail -f api.log
```

### Observability Stack (Optional)
```bash
# Add Prometheus + Grafana for production
docker-compose -f docker-compose.prod.yml up

# Access Grafana at http://localhost:3001
# Default: admin / admin
```

## API Documentation

Once the backend is running, visit:

**http://localhost:5000/docs** (Swagger UI)
**http://localhost:5000/redoc** (ReDoc)

These auto-generated docs show all endpoints, parameters, and response schemas.

## Database Schema

### OpenSearch Index: `cruises`
```json
{
  "cruise_name": "string",
  "destination": "string",
  "price_per_person": "number",
  "season": "enum(spring|summer|fall|winter)",
  "kids_friendly": "boolean",
  "kids_excursions": "text",
  "onboard_activities": "text",
  "description": "text",
  "description_vector": "vector(1536)"  // OpenAI embedding
}
```

### PostgreSQL Table: `cruise_data`
```sql
CREATE TABLE cruise_data (
  id SERIAL PRIMARY KEY,
  cruise_id VARCHAR UNIQUE,
  cruise_name TEXT,
  destination TEXT,
  description TEXT,
  description_vector VECTOR(1536),  -- pgvector
  metadata JSONB,  -- {price, season, activities, etc}
  created_at TIMESTAMP DEFAULT NOW()
);
```

## Success Criteria

✅ You've successfully set up the application when:

1. Frontend loads at http://localhost:3000
2. Keyword search returns 5-8 results
3. Budget search filters by price
4. Seasonal search shows correct season
5. AI Recommendation button generates text
6. No errors in browser console
7. API response time < 500ms
8. Cruise cards display correctly on mobile

## Common Commands Reference

```bash
# Frontend
npm run dev              # Start development server
npm run build           # Production build
npm run start           # Start production server
npm run lint            # Check code quality

# Backend
python api_server.py    # Start API (from cruise-recommendation)
python ingest_cruise_data.py  # Ingest sample data

# Containers
podman ps              # List running containers
podman logs opensearch # View OpenSearch logs
podman restart opensearch  # Restart service

# Database
psql -h localhost -U postgres -d cruise_db  # PostgreSQL CLI
curl -u admin:admin http://localhost:9200/_health  # OpenSearch health
```

## Need Help?

1. **Browser Issues**: F12 → Console tab for errors
2. **API Issues**: Check http://localhost:5000/health
3. **Data Issues**: Run `python ingest_cruise_data.py` again
4. **TypeScript Issues**: `npm install @types/node @types/react`
5. **Port Conflicts**: Change ports in `.env.local` and `api_server.py`

---

You're now ready to explore and learn from a production-grade RAG system! 🚀

For more learning, check out:
- [COMPARISON_ANALYSIS.md](../cruise-recommendation/COMPARISON_ANALYSIS.md) - OpenSearch vs pgvector
- [HYBRID_SEARCH_EXPLAINED.md](../cruise-recommendation/HYBRID_SEARCH_EXPLAINED.md) - How hybrid search works
- [agent_opensearch_enhanced.py](../cruise-recommendation/agent_opensearch_enhanced.py) - Detailed logging example
