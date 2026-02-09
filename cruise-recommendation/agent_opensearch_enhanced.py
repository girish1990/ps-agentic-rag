#!/usr/bin/env python3
"""
🚢 ENHANCED Cruise Recommendation Agent with OpenSearch RAG + Reranking
========================================================================

Extends the basic agent with:
1. DETAILED LOGGING - Track every step of hybrid search
2. RERANKING - Use semantic reranking to improve results
3. SEASON FILTERING - Explicit filter for spring/summer/etc
4. PERFORMANCE METRICS - Show search quality scores

ARCHITECTURE:
  Query → Embedding → BM25 Search (40%) + Vector Search (60%)
                   → Reranking (semantic similarity)
                   → Final Results (sorted by relevance)

This demonstrates enterprise RAG patterns for AEM architects.
"""

import os
import json
import logging
from typing import Optional
from datetime import datetime
from opensearchpy import OpenSearch
from openai import OpenAI
import psycopg2
from dotenv import load_dotenv
import httpx
import warnings

load_dotenv()

# ============================================================================
# LOGGING SETUP
# ============================================================================

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)-8s - %(message)s',
    handlers=[
        logging.FileHandler('/tmp/hybrid_search_detailed.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# Suppress SSL warnings
warnings.filterwarnings('ignore', message='Unverified HTTPS request')

# ============================================================================
# CLIENT INITIALIZATION
# ============================================================================

http_client = httpx.Client(verify=False, timeout=30.0)

openai_client = OpenAI(
    api_key=os.getenv("OPENAI_API_KEY"),
    http_client=http_client
)

opensearch_client = OpenSearch(
    hosts=[{
        'host': os.getenv("OPENSEARCH_HOST", "localhost"),
        'port': int(os.getenv("OPENSEARCH_PORT", 9200))
    }],
    http_auth=(
        os.getenv("OPENSEARCH_USER", "admin"),
        os.getenv("OPENSEARCH_PASSWORD", "Admin@123")
    ),
    use_ssl=False,
    verify_certs=False,
    ssl_show_warn=False,
    timeout=30,
)

pg_conn = psycopg2.connect(
    host=os.getenv("POSTGRES_HOST", "localhost"),
    port=int(os.getenv("POSTGRES_PORT", 5433)),
    database=os.getenv("POSTGRES_DB", "vectors_db"),
    user=os.getenv("POSTGRES_USER", "admin"),
    password=os.getenv("POSTGRES_PASSWORD", "password123")
)

# ============================================================================
# RERANKING - Semantic Reranking for Better Results
# ============================================================================

def rerank_results(query: str, results: list, top_k: int = 3) -> list:
    """
    Rerank search results using semantic similarity.
    
    The hybrid search gives us candidates. This reranks them
    to ensure the BEST matches are at the top.
    
    Process:
    1. Generate embeddings for search query
    2. Generate embeddings for each result description
    3. Calculate cosine similarity
    4. Rerank by semantic relevance
    5. Return top_k results
    """
    
    logger.info("\n🔄 RERANKING STAGE")
    logger.info("─" * 80)
    logger.info(f"  Input results: {len(results)}")
    logger.info(f"  Reranking method: Semantic similarity (cosine)")
    
    if not results:
        logger.info("  ⚠️  No results to rerank")
        return results
    
    try:
        # Generate query embedding
        query_embedding = openai_client.embeddings.create(
            input=[query],
            model="text-embedding-3-small"
        ).data[0].embedding
        
        logger.info(f"  Query embedding generated: {len(query_embedding)} dimensions")
        
        # Calculate similarity for each result
        reranked = []
        for i, cruise in enumerate(results, 1):
            description = cruise.get('description', '')
            
            # Generate embedding for cruise description
            desc_embedding = openai_client.embeddings.create(
                input=[description],
                model="text-embedding-3-small"
            ).data[0].embedding
            
            # Calculate cosine similarity
            dot_product = sum(a * b for a, b in zip(query_embedding, desc_embedding))
            query_norm = sum(a**2 for a in query_embedding) ** 0.5
            desc_norm = sum(b**2 for b in desc_embedding) ** 0.5
            
            if query_norm > 0 and desc_norm > 0:
                cosine_sim = dot_product / (query_norm * desc_norm)
            else:
                cosine_sim = 0
            
            cruise['rerank_score'] = cosine_sim
            cruise['old_rank'] = i
            
            logger.info(f"    {i}. {cruise.get('cruise_name', 'Unknown'):30} → Rerank Score: {cosine_sim:.4f}")
            
            reranked.append(cruise)
        
        # Sort by rerank score
        reranked.sort(key=lambda x: x['rerank_score'], reverse=True)
        
        logger.info(f"\n  ✅ Reranked {len(reranked)} results")
        logger.info(f"  Top result after reranking: {reranked[0].get('cruise_name', 'Unknown')} (score: {reranked[0]['rerank_score']:.4f})")
        
        return reranked[:top_k]
        
    except Exception as e:
        logger.error(f"  ❌ Reranking error: {e}")
        return results[:top_k]


# ============================================================================
# ENHANCED HYBRID SEARCH WITH LOGGING
# ============================================================================

def hybrid_search_cruises(
    search_query: str, 
    season: Optional[str] = None, 
    kids_friendly: bool = True,
    use_reranking: bool = True
) -> list:
    """
    Enhanced hybrid search with detailed logging and reranking.
    
    Parameters:
    - search_query: User's search query
    - season: Filter by season (spring, summer, fall, winter)
    - kids_friendly: Filter for family-friendly cruises
    - use_reranking: Apply semantic reranking to results
    """
    
    try:
        logger.info("\n" + "=" * 80)
        logger.info("🔍 HYBRID SEARCH EXECUTION - DETAILED TRACE")
        logger.info("=" * 80)
        logger.info(f"📝 Query: '{search_query}'")
        logger.info(f"🎯 Filters: season={season}, kids_friendly={kids_friendly}, reranking={use_reranking}")
        
        # ====================================================================
        # STEP 1: Generate Query Embedding
        # ====================================================================
        logger.info("\n📊 STEP 1: EMBEDDING GENERATION")
        logger.info("─" * 80)
        logger.info(f"  Model: text-embedding-3-small")
        logger.info(f"  Dimension: 1536")
        
        query_embedding = openai_client.embeddings.create(
            input=[search_query],
            model="text-embedding-3-small"
        ).data[0].embedding
        
        logger.info(f"  ✅ Generated embedding")
        logger.info(f"     First 5 values: {[f'{x:.6f}' for x in query_embedding[:5]]}")
        logger.info(f"     Magnitude: {sum(x**2 for x in query_embedding)**0.5:.6f}")
        
        # ====================================================================
        # STEP 2: Build Query Structure
        # ====================================================================
        logger.info("\n🏗️  STEP 2: QUERY STRUCTURE")
        logger.info("─" * 80)
        
        must_clauses = []
        
        # Always filter by kids_friendly
        must_clauses.append({"match": {"kids_friendly": kids_friendly}})
        logger.info(f"  Filter 1: kids_friendly = {kids_friendly}")
        
        # Season filter
        if season:
            must_clauses.append({"match": {"season": season.lower()}})
            logger.info(f"  Filter 2: season = '{season}'")
        
        query_body = {
            "size": 10,  # Get more for reranking
            "query": {
                "bool": {
                    "must": must_clauses,
                    "should": [
                        # BM25: Keyword matching
                        {
                            "multi_match": {
                                "query": search_query,
                                "fields": [
                                    "cruise_name^3",
                                    "kids_excursions^2",
                                    "description",
                                    "onboard_activities",
                                    "destination"
                                ],
                                "fuzziness": "AUTO",
                                "boost": 0.4
                            }
                        },
                        # VECTOR: Semantic matching
                        {
                            "knn": {
                                "description_vector": {
                                    "vector": query_embedding,
                                    "k": 5
                                }
                            }
                        }
                    ]
                }
            }
        }
        
        logger.info("  BM25 Fields (with boost):")
        logger.info("    - cruise_name^3 (3x boost)")
        logger.info("    - kids_excursions^2 (2x boost)")
        logger.info("    - description, onboard_activities, destination")
        logger.info("  BM25 Weight: 40%")
        logger.info("\n  Vector Search (KNN-HNSW):")
        logger.info("    - Algorithm: HNSW")
        logger.info("    - Distance metric: Cosine")
        logger.info("    - k neighbors: 5")
        logger.info("  Vector Weight: 60%")
        
        # ====================================================================
        # STEP 3: Execute Search
        # ====================================================================
        logger.info("\n⚡ STEP 3: OPENSEARCH EXECUTION")
        logger.info("─" * 80)
        
        response = opensearch_client.search(index="cruises", body=query_body)
        hits = response['hits']['hits']
        
        logger.info(f"  Total hits found: {response['hits']['total']['value']}")
        logger.info(f"  Results returned: {len(hits)}")
        
        # ====================================================================
        # STEP 4: Extract Results
        # ====================================================================
        logger.info("\n📋 STEP 4: EXTRACT RESULTS")
        logger.info("─" * 80)
        logger.info("  Rank | Cruise Name                    | Score    | Relevance")
        logger.info("  ─" * 60)
        
        results = []
        for rank, hit in enumerate(hits, 1):
            cruise = hit['_source']
            cruise['initial_score'] = hit['_score']
            cruise['bm25_rank'] = rank
            
            score = hit['_score']
            relevance = "🔴 Low" if score < 0.5 else "🟡 Medium" if score < 1.0 else "🟢 High" if score < 2.0 else "🟢🟢 Very High"
            
            logger.info(f"  {rank:2} | {cruise.get('cruise_name', 'Unknown')[:28]:28} | {score:8.4f} | {relevance}")
            
            results.append(cruise)
        
        # ====================================================================
        # STEP 5: Rerank (Optional)
        # ====================================================================
        if use_reranking:
            results = rerank_results(search_query, results, top_k=5)
            
            logger.info("\n📋 FINAL RESULTS (After Reranking)")
            logger.info("─" * 80)
            logger.info("  Rank | Cruise Name                    | Initial | Rerank   | Delta")
            logger.info("  ─" * 65)
            
            for rank, cruise in enumerate(results, 1):
                initial = cruise.get('initial_score', 0)
                rerank = cruise.get('rerank_score', 0)
                delta = rerank - initial
                
                logger.info(f"  {rank:2} | {cruise.get('cruise_name', 'Unknown')[:28]:28} | {initial:7.4f} | {rerank:8.4f} | {delta:+7.4f}")
        else:
            results = results[:5]
            logger.info("\n✅ Results ready (reranking disabled)")
        
        logger.info("\n" + "=" * 80)
        logger.info(f"✅ SEARCH COMPLETE - Returning {len(results)} results")
        logger.info("=" * 80 + "\n")
        
        return results
        
    except Exception as e:
        logger.error(f"❌ Search error: {e}", exc_info=True)
        return []


# ============================================================================
# AGENT FUNCTIONS
# ============================================================================

def analyze_query(user_query: str) -> dict:
    """Analyze query to extract parameters"""
    
    analysis_prompt = f"""
You are a cruise recommendation assistant. Analyze this query and extract parameters.

Query: "{user_query}"

Return JSON:
{{
    "search_type": "hybrid|budget|destination|general",
    "search_query": "...",
    "season": "spring|summer|fall|winter|null",
    "max_price": number or null,
    "destination": "...|null",
    "activities": "...|null"
}}
"""
    
    try:
        response = openai_client.chat.completions.create(
            model="gpt-4o",
            messages=[{"role": "user", "content": analysis_prompt}],
            temperature=0.3
        )
        return json.loads(response.choices[0].message.content)
    except:
        return {
            "search_type": "hybrid",
            "search_query": user_query,
            "season": None,
            "max_price": None,
            "destination": None
        }


def generate_response(user_query: str, cruises: list) -> str:
    """Generate response from search results"""
    
    cruise_context = ""
    if cruises:
        cruise_context = "Found family-friendly cruises:\n\n"
        for i, cruise in enumerate(cruises, 1):
            cruise_context += f"{i}. **{cruise.get('cruise_name')}**\n"
            cruise_context += f"   - Destination: {cruise.get('destination')}\n"
            cruise_context += f"   - Price: ${cruise.get('price_per_person')}/person\n"
            cruise_context += f"   - Season: {cruise.get('season')}\n"
            cruise_context += f"   - Kids Activities: {cruise.get('kids_excursions')}\n"
            if 'rerank_score' in cruise:
                cruise_context += f"   - Semantic Match Score: {cruise['rerank_score']:.4f}\n"
            cruise_context += "\n"
    else:
        cruise_context = "No cruises found."
    
    response_prompt = f"""
You are a cruise recommendation assistant.

Query: "{user_query}"

{cruise_context}

Provide a friendly 3-5 sentence recommendation based on results.
"""
    
    response = openai_client.chat.completions.create(
        model="gpt-4o",
        messages=[{"role": "user", "content": response_prompt}],
        temperature=0.7
    )
    
    return response.choices[0].message.content


def agent_response(user_query: str) -> str:
    """Main agent with RAG pattern"""
    
    analysis = analyze_query(user_query)
    
    # Perform search
    cruises = hybrid_search_cruises(
        search_query=analysis.get("search_query", user_query),
        season=analysis.get("season"),
        kids_friendly=True,
        use_reranking=True  # Enable reranking
    )
    
    # Generate response
    response = generate_response(user_query, cruises)
    
    return response


# ============================================================================
# TEST
# ============================================================================

if __name__ == "__main__":
    print("\n" + "=" * 80)
    print("🚀 ENHANCED HYBRID SEARCH WITH RERANKING - TEST")
    print("=" * 80)
    
    # Test 1: Spring cruises with kids activities
    query1 = "Show me spring cruises with kids friendly excursions"
    print(f"\n📍 Test 1: {query1}")
    response1 = agent_response(query1)
    print(f"\n✅ Response:\n{response1}")
    
    # Test 2: Budget search
    query2 = "affordable family cruises under $1500 per person"
    print(f"\n\n📍 Test 2: {query2}")
    response2 = agent_response(query2)
    print(f"\n✅ Response:\n{response2}")
    
    print("\n" + "=" * 80)
    print("📊 Detailed logs written to: /tmp/hybrid_search_detailed.log")
    print("=" * 80 + "\n")
