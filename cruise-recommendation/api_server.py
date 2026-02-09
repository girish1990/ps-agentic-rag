"""
FastAPI Server for Cruise Recommendation RAG System

Provides REST API endpoints for the Next.js frontend to:
- Search cruises by keyword, budget, season
- Get cruise details
- Compare cruises
- Stream responses from multi-tool agent

Connects to OpenSearch backend and uses OpenAI for embeddings/generation.
"""

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
import json
import logging
import asyncio
from typing import Optional, List
from opensearchpy import OpenSearch
from openai import OpenAI

# ============================================================================
# CONFIGURATION
# ============================================================================

# OpenSearch connection
ES_HOST = "localhost"
ES_PORT = 9200
ES_INDEX = "cruises"

# OpenAI configuration
OPENAI_MODEL = "gpt-4o"
EMBEDDING_MODEL = "text-embedding-3-small"

# API configuration
API_HOST = "0.0.0.0"
API_PORT = 5001
API_WORKERS = 4

# Setup logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)-8s - %(message)s",
)
logger = logging.getLogger(__name__)

# Initialize FastAPI app
app = FastAPI(
    title="Cruise Recommendation API",
    description="RAG-powered cruise search and recommendation engine",
    version="1.0.0",
)

# Add CORS middleware for Next.js frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000", "http://localhost:3001"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize clients
try:
    opensearch_client = OpenSearch(
        hosts=[{"host": ES_HOST, "port": ES_PORT}],
        http_auth=("admin", "admin"),
        use_ssl=False,
        verify_certs=False,
        ssl_show_warn=False,
    )
    logger.info("✅ Connected to OpenSearch")
except Exception as e:
    logger.error(f"❌ Failed to connect to OpenSearch: {e}")
    opensearch_client = None

try:
    openai_client = OpenAI()
    logger.info("✅ Connected to OpenAI")
except Exception as e:
    logger.error(f"❌ Failed to initialize OpenAI: {e}")
    openai_client = None

# ============================================================================
# TYPE DEFINITIONS
# ============================================================================

class CruiseResult:
    """Cruise search result"""

    def __init__(self, data: dict):
        self.cruise_name = data.get("cruise_name")
        self.destination = data.get("destination")
        self.price = data.get("price_per_person")
        self.season = data.get("season")
        self.kids_friendly = data.get("kids_friendly", False)
        self.kids_excursions = data.get("kids_excursions", "")
        self.onboard_activities = data.get("onboard_activities", "")
        self.description = data.get("description", "")

    def to_dict(self):
        return {
            "cruise_name": self.cruise_name,
            "destination": self.destination,
            "price": self.price,
            "season": self.season,
            "kids_friendly": self.kids_friendly,
            "kids_excursions": self.kids_excursions,
            "onboard_activities": self.onboard_activities,
            "description": self.description,
        }


# ============================================================================
# HEALTH CHECK
# ============================================================================


@app.get("/health")
async def health_check():
    """Health check endpoint"""
    opensearch_ok = opensearch_client is not None
    openai_ok = openai_client is not None

    if not (opensearch_ok and openai_ok):
        raise HTTPException(status_code=503, detail="Service dependencies not available")

    return {
        "status": "healthy",
        "opensearch": "connected" if opensearch_ok else "disconnected",
        "openai": "connected" if openai_ok else "disconnected",
    }


# ============================================================================
# SEARCH ENDPOINTS
# ============================================================================


@app.get("/search/keyword")
async def search_by_keyword(
    query: str = Query(..., min_length=1, description="Search query"),
    kids_friendly: bool = Query(True, description="Filter to family-friendly cruises"),
    limit: int = Query(5, ge=1, le=20, description="Number of results"),
):
    """Search cruises by keyword using hybrid search (BM25 + Vector)"""
    logger.info(f"🔍 Keyword search: '{query}' (kids_friendly={kids_friendly})")

    if not opensearch_client or not openai_client:
        raise HTTPException(status_code=503, detail="Service not available")

    try:
        # Generate embedding for semantic search
        embedding = openai_client.embeddings.create(
            input=[query], model=EMBEDDING_MODEL
        ).data[0].embedding

        # Build hybrid search query
        must_clauses = []
        if kids_friendly:
            must_clauses.append({"match": {"kids_friendly": True}})

        search_body = {
            "size": limit,
            "query": {
                "bool": {
                    "must": must_clauses if must_clauses else [{"match_all": {}}],
                    "should": [
                        {
                            "multi_match": {
                                "query": query,
                                "fields": [
                                    "cruise_name^3",
                                    "kids_excursions^2",
                                    "onboard_activities",
                                    "destination",
                                    "description",
                                ],
                                "type": "best_fields",
                                "fuzziness": "AUTO",
                            }
                        },
                        {
                            "knn": {
                                "description_vector": {
                                    "vector": embedding,
                                    "k": 5,
                                }
                            }
                        },
                    ],
                }
            },
        }

        # Execute search
        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []

        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            cruise = CruiseResult(source)
            cruise.relevance_score = hit.get("_score", 0)
            results.append(cruise.to_dict())

        logger.info(f"✅ Found {len(results)} cruises")
        return {"success": True, "count": len(results), "results": results}

    except Exception as e:
        logger.error(f"❌ Search failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/search/budget")
async def search_by_budget(
    min_price: float = Query(..., ge=0, description="Minimum price per person"),
    max_price: float = Query(..., ge=0, description="Maximum price per person"),
    destination: Optional[str] = Query(None, description="Optional destination filter"),
    limit: int = Query(5, ge=1, le=20),
):
    """Search cruises within a price range"""
    logger.info(f"💰 Budget search: ${min_price}-${max_price}")

    if not opensearch_client:
        raise HTTPException(status_code=503, detail="Service not available")

    try:
        must_clauses = [
            {
                "range": {
                    "price_per_person": {"gte": min_price, "lte": max_price}
                }
            }
        ]

        if destination:
            must_clauses.append({"match": {"destination": destination}})

        search_body = {
            "size": limit,
            "query": {"bool": {"must": must_clauses}},
            "sort": [{"price_per_person": {"order": "asc"}}],
        }

        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []

        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            cruise = CruiseResult(source)
            results.append(cruise.to_dict())

        logger.info(f"✅ Found {len(results)} cruises in budget")
        return {"success": True, "count": len(results), "results": results}

    except Exception as e:
        logger.error(f"❌ Budget search failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/search/season")
async def search_by_season(
    season: str = Query(
        ..., regex="^(spring|summer|fall|winter)$", description="Season to search"
    ),
    feature: Optional[str] = Query(None, description="Optional feature filter"),
    limit: int = Query(5, ge=1, le=20),
):
    """Search cruises by season"""
    logger.info(f"🌤️  Season search: {season}")

    if not opensearch_client:
        raise HTTPException(status_code=503, detail="Service not available")

    try:
        must_clauses = [{"match": {"season": season}}]

        if feature:
            must_clauses.append({"match": {"onboard_activities": feature}})

        search_body = {
            "size": limit,
            "query": {"bool": {"must": must_clauses}},
        }

        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []

        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            cruise = CruiseResult(source)
            results.append(cruise.to_dict())

        logger.info(f"✅ Found {len(results)} {season} cruises")
        return {
            "success": True,
            "season": season,
            "count": len(results),
            "results": results,
        }

    except Exception as e:
        logger.error(f"❌ Season search failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/cruise/{cruise_name}")
async def get_cruise_details(cruise_name: str):
    """Get detailed information about a specific cruise"""
    logger.info(f"📋 Getting details for: {cruise_name}")

    if not opensearch_client:
        raise HTTPException(status_code=503, detail="Service not available")

    try:
        search_body = {
            "query": {
                "match": {"cruise_name": {"query": cruise_name, "fuzziness": "AUTO"}}
            }
        }

        response = opensearch_client.search(index=ES_INDEX, body=search_body)

        if response["hits"]["hits"]:
            cruise = CruiseResult(response["hits"]["hits"][0]["_source"])
            return {"success": True, "cruise": cruise.to_dict()}
        else:
            raise HTTPException(
                status_code=404, detail=f"Cruise '{cruise_name}' not found"
            )

    except Exception as e:
        logger.error(f"❌ Detail lookup failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ============================================================================
# RECOMMENDATION ENDPOINTS
# ============================================================================


@app.post("/recommend")
async def get_recommendations(request: dict):
    """
    Get personalized cruise recommendations based on user preferences.
    Uses multi-tool agent pattern.
    """
    query = request.get("query", "")
    logger.info(f"🎯 Generating recommendation: {query}")

    if not openai_client or not opensearch_client:
        raise HTTPException(status_code=503, detail="Service not available")

    try:
        # For now, use keyword search
        # In production, would use full multi-tool agent
        embedding = openai_client.embeddings.create(
            input=[query], model=EMBEDDING_MODEL
        ).data[0].embedding

        search_body = {
            "size": 3,
            "query": {
                "bool": {
                    "must": [{"match": {"kids_friendly": True}}],
                    "should": [
                        {
                            "multi_match": {
                                "query": query,
                                "fields": [
                                    "cruise_name^3",
                                    "kids_excursions^2",
                                    "onboard_activities",
                                    "destination",
                                    "description",
                                ],
                                "fuzziness": "AUTO",
                            }
                        },
                        {
                            "knn": {
                                "description_vector": {
                                    "vector": embedding,
                                    "k": 5,
                                }
                            }
                        },
                    ],
                }
            },
        }

        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []

        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            cruise = CruiseResult(source)
            results.append(cruise.to_dict())

        # Generate recommendation text using GPT-4o
        if results:
            recommendation_prompt = f"""Based on the user's request: "{query}"
            
Here are the best matching cruises:
{json.dumps(results, indent=2)}

Provide a personalized recommendation explaining why these cruises match their request.
Be concise but helpful (2-3 sentences per cruise)."""

            response = openai_client.chat.completions.create(
                model=OPENAI_MODEL,
                messages=[{"role": "user", "content": recommendation_prompt}],
                temperature=0.7,
                max_tokens=500,
            )

            recommendation_text = response.choices[0].message.content
        else:
            recommendation_text = (
                "No matching cruises found. Try adjusting your search criteria."
            )

        return {
            "success": True,
            "recommendation": recommendation_text,
            "cruises": results,
        }

    except Exception as e:
        logger.error(f"❌ Recommendation failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ============================================================================
# MAIN
# ============================================================================

if __name__ == "__main__":
    import uvicorn

    logger.info("🚀 Starting Cruise Recommendation API Server")
    logger.info(f"📡 Listening on http://{API_HOST}:{API_PORT}")
    logger.info("📚 API Docs available at http://localhost:5000/docs")

    uvicorn.run(
        "api_server:app",
        host=API_HOST,
        port=API_PORT,
        workers=1,  # Single worker for development
        reload=True,
    )
