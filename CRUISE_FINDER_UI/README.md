# Cruise Finder UI - Next.js Frontend

Complete full-stack web application for the RAG-powered cruise recommendation system. This is a production-ready Next.js app that connects to the Python FastAPI backend.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Next.js Frontend (3000)                   │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  - SearchForm (Keyword/Budget/Season)               │  │
│  │  - CruiseResults (Grid display)                     │  │
│  │  - CruiseCard (Individual cruise)                   │  │
│  │  - RecommendationPanel (AI recommendations)         │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
              ↓ (HTTP requests via /api routes)
┌─────────────────────────────────────────────────────────────┐
│              FastAPI Backend (5000)                         │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  - GET  /api/search/keyword                        │  │
│  │  - GET  /api/search/budget                         │  │
│  │  - GET  /api/search/season                         │  │
│  │  - POST /api/recommend                             │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
              ↓ (Hybrid search queries)
┌─────────────────────────────────────────────────────────────┐
│        OpenSearch (9200) + OpenAI APIs                      │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  - BM25 keyword search (40%)                        │  │
│  │  - Vector semantic search (60%)                     │  │
│  │  - Text embeddings (1536d)                          │  │
│  │  - LLM generation (GPT-4o)                          │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Quick Start

### Prerequisites
- Node.js 18+ and npm
- Python 3.8+
- OpenAI API key
- OpenSearch and PostgreSQL running

### 1️⃣ Start the Backend API Server

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# Set your OpenAI API key
export OPENAI_API_KEY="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"

# Start the FastAPI server (runs on port 5001)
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

### 2️⃣ Start the Frontend (in another terminal)

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/CRUISE_FINDER_UI

# Install dependencies
npm install

# Start the Next.js dev server (runs on port 3000)
npm run dev
```

**Expected output:**
```
▲ Next.js 14.2.35
- Local:        http://localhost:3000
✓ Ready in 1245ms
```

### 3️⃣ Open in Browser

Visit **http://localhost:3000** and start searching for cruises!

---

## Installation Details

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/CRUISE_FINDER_UI
npm install
```

### 2. Start the Python Backend

In another terminal:

```bash
cd /Users/girnatas0/learning/WS/genAI/ps-agentic-rag/cruise-recommendation

# Install Python dependencies
pip install fastapi uvicorn opensearch-py openai

# Start the API server
python api_server.py
```

Expected output:
```
🚀 Starting Cruise Recommendation API Server
📡 Listening on http://0.0.0.0:5000
📚 API Docs available at http://localhost:5000/docs
✅ Connected to OpenSearch
✅ Connected to OpenAI
```

### 3. Start the Next.js Frontend

Back in the cruise-finder-ui directory:

```bash
npm run dev
```

Expected output:
```
  ▲ Next.js 14.0.0
  - Local:        http://localhost:3000
  - Environments: .env.local

✓ Ready in 1234ms
```

### 4. Open in Browser

Visit [http://localhost:3000](http://localhost:3000)

## Features

### 🔍 Keyword Search
- Natural language cruise search
- Combines BM25 exact matching with semantic vectors
- Auto-detects activities, destinations, features
- Family-friendly filter

### 💰 Budget Search
- Filter by price range
- Sort results by best value
- Optional destination filter

### 🌤️ Seasonal Search
- Spring/Summer/Fall/Winter filtering
- Optional feature matching (water activities, kids clubs, etc.)

### 🤖 AI Recommendations
- GPT-4o generates personalized recommendations
- Explains why each cruise matches your preferences
- One-click recommendation generation

### 📊 Detailed Cruise Information
- Expandable cruise cards
- Photos and descriptions
- Price breakdown
- Family amenities highlighted
- Activity/feature tags

## Project Structure

```
cruise-finder-ui/
├── src/
│   ├── app/
│   │   ├── layout.tsx          # Root layout with header/footer
│   │   ├── page.tsx            # Main search page
│   │   ├── globals.css         # Tailwind styles
│   │   └── providers.tsx       # React providers wrapper
│   ├── components/
│   │   ├── SearchForm.tsx      # Dynamic search form
│   │   ├── CruiseResults.tsx   # Results grid
│   │   ├── CruiseCard.tsx      # Individual cruise card
│   │   └── RecommendationPanel.tsx  # AI recommendations
│   ├── hooks/                  # Custom React hooks
│   ├── lib/                    # Utility functions
│   └── types/                  # TypeScript types
├── package.json
├── tsconfig.json
├── next.config.ts
├── tailwind.config.ts
├── postcss.config.js
└── .env.local
```

## Backend API Endpoints

### GET /health
Check backend health
```bash
curl http://localhost:5000/health
```

### GET /api/search/keyword
Search by keywords
```bash
curl "http://localhost:5000/api/search/keyword?query=Caribbean+water+activities&kids_friendly=true"
```

### GET /api/search/budget
Search by price range
```bash
curl "http://localhost:5000/api/search/budget?min_price=500&max_price=2000&destination=Caribbean"
```

### GET /api/search/season
Search by season
```bash
curl "http://localhost:5000/api/search/season?season=summer&feature=water+activities"
```

### POST /api/recommend
Get AI recommendations
```bash
curl -X POST http://localhost:5000/api/recommend \
  -H "Content-Type: application/json" \
  -d '{"query":"affordable family cruises in summer"}'
```

## Styling

Uses **Tailwind CSS** with custom components:

- `.cruise-card` - Card hover effects
- `.badge-*` - Colored badges
- `.btn-primary` / `.btn-secondary` - Button styles
- `.animate-fade-in` - Entrance animations
- `.animate-pulse` - Loading skeletons

All components are responsive and mobile-first.

## Environment Variables

`.env.local` configuration:

```env
# API Connection
NEXT_PUBLIC_API_URL=http://localhost:5000
NEXT_PUBLIC_API_TIMEOUT=30000
```

## Performance Optimizations

1. **Lazy Loading**: Images and heavy components load on-demand
2. **Pagination**: Results limited to 20 per page
3. **Caching**: Browser caches cruise data for 5 minutes
4. **Code Splitting**: Components split for faster initial load
5. **Compression**: Gzip compression for API responses

## Testing

### Test Search Queries

1. **Keyword**: "Show me spring cruises with kids friendly excursions"
2. **Budget**: Min $500, Max $1500
3. **Season**: Summer with kids clubs
4. **Complex**: "affordable Caribbean cruise with water activities"

### Expected Results

All queries should return 5-8 matching cruises from the test dataset.

## Deployment

### Vercel (Recommended)

```bash
# Connect your GitHub repo to Vercel
# Add environment variables in Vercel dashboard
# Auto-deploys on push to main

npm run build
npm run start
```

### AWS EC2

```bash
# Build
npm run build

# Start with PM2
pm2 start "npm start" --name cruise-finder

# Nginx reverse proxy on port 80
```

### Docker

```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY . .
RUN npm ci
RUN npm run build
EXPOSE 3000
CMD ["npm", "start"]
```

## Monitoring

### Key Metrics to Track

1. **Frontend**: Lighthouse score (>90), Core Web Vitals
2. **API Latency**: OpenSearch query time (<500ms)
3. **Error Rate**: Failed API calls (<1%)
4. **User Engagement**: Search-to-result time

### Debug Mode

Add `?debug=true` to URL for detailed logging:
- Network request details
- Component re-renders
- Search algorithm steps

## Troubleshooting

### Frontend won't start
```bash
# Clear Next.js cache
rm -rf .next
npm run dev
```

### Backend connection error
```bash
# Check if API is running
curl http://localhost:5000/health

# Check OpenSearch
curl -u admin:admin http://localhost:9200/cruises/_search
```

### No results found
1. Verify cruise data was indexed: `python ingest_cruise_data.py`
2. Check OpenSearch logs: `podman logs opensearch`
3. Try simpler queries first

## Next Steps

1. **Add Filtering**: Multiple filters (destination, price range, season)
2. **Bookmarks**: Save favorite cruises
3. **Comparisons**: Side-by-side cruise comparison
4. **Reviews**: User ratings and reviews
5. **Booking Integration**: Connect to cruise booking systems
6. **Analytics**: Track search patterns and conversions

## Learning Resources

- [Next.js Documentation](https://nextjs.org/docs)
- [Tailwind CSS](https://tailwindcss.com)
- [FastAPI](https://fastapi.tiangolo.com)
- [OpenSearch Python Client](https://opensearch.org/docs/latest/clients/python/)
- [OpenAI API](https://platform.openai.com/docs)

## Support

For issues or questions:

1. Check the [Troubleshooting](#troubleshooting) section
2. Review logs in `/tmp/multi_tool_agent.log` and `/tmp/comparison.log`
3. Verify all services are running:
   ```bash
   podman ps  # Check containers
   curl http://localhost:5000/health  # Check API
   npm run dev  # Check frontend
   ```

---

Built with ❤️ as a learning project for RAG systems and enterprise search patterns.
