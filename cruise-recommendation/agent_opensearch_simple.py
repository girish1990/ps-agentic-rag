#!/usr/bin/env python3
"""
🚢 Cruise Recommendation Agent - Direct OpenAI Implementation
============================================================

A RAG agent that uses OpenSearch hybrid search (BM25 + Vector)
to find the best cruise recommendations for families.

Features:
- Hybrid search combining keyword (BM25) and semantic (vector) search
- Direct OpenAI integration for intelligent responses
- Family-friendly cruise recommendations
- Budget and destination filtering
"""

import os
import json
from typing import Optional
from datetime import datetime
from opensearchpy import OpenSearch
from openai import OpenAI
import psycopg2
from dotenv import load_dotenv
import httpx
import warnings

load_dotenv()

# Suppress SSL warnings for development
warnings.filterwarnings('ignore', message='Unverified HTTPS request')

# Create a custom HTTP client with SSL verification disabled (for development only)
http_client = httpx.Client(
    verify=False,
    timeout=30.0
)

# Initialize clients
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
    use_ssl=False,  # Local development: use HTTP instead of HTTPS
    verify_certs=False,  # Disable certificate verification for local setup
    ssl_show_warn=False,  # Suppress SSL warnings
    timeout=30,
)

# PostgreSQL connection for pgvector backup
pg_conn = psycopg2.connect(
    host=os.getenv("POSTGRES_HOST", "localhost"),
    port=int(os.getenv("POSTGRES_PORT", 5433)),
    database=os.getenv("POSTGRES_DB", "vectors_db"),
    user=os.getenv("POSTGRES_USER", "admin"),
    password=os.getenv("POSTGRES_PASSWORD", "password123")
)

# ============================================================================
# SEARCH FUNCTIONS
# ============================================================================

def hybrid_search_cruises(search_query: str, season: Optional[str] = None, kids_friendly: bool = True) -> list:
    """
    Perform hybrid search on cruise data combining:
    - BM25 (keyword/full-text search) 
    - Vector search (semantic/meaning-based search)
    
    Returns matching cruises with hybrid relevance scoring.
    """
    
    try:
        # Generate query embedding
        query_embedding = openai_client.embeddings.create(
            input=[search_query],
            model="text-embedding-3-small"
        ).data[0].embedding
        
        # Build OpenSearch query with hybrid search
        must_clauses = []
        
        # Always filter by kids_friendly
        must_clauses.append({
            "match": {
                "kids_friendly": kids_friendly
            }
        })
        
        # Optional season filter
        if season:
            must_clauses.append({
                "match": {
                    "season": season
                }
            })
        
        query_body = {
            "size": 5,
            "query": {
                "bool": {
                    "must": must_clauses,
                    "should": [
                        # BM25 Search (keyword matching) - weight: 40%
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
                        # Vector Search (semantic matching) - weight: 60%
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
        
        # Execute search
        response = opensearch_client.search(index="cruises", body=query_body)
        
        # Extract and return results
        results = []
        for hit in response['hits']['hits']:
            cruise = hit['_source']
            cruise['relevance_score'] = hit['_score']
            results.append(cruise)
        
        return results
        
    except Exception as e:
        print(f"❌ Search error: {e}")
        return []


def filter_cruises_by_budget(max_price: float, activities: Optional[str] = None) -> list:
    """Filter cruises by budget and optional activities"""
    
    try:
        query_body = {
            "size": 5,
            "query": {
                "bool": {
                    "must": [
                        {"range": {"price_per_person": {"lte": max_price}}},
                        {"match": {"kids_friendly": True}}
                    ]
                }
            }
        }
        
        if activities:
            query_body["query"]["bool"]["should"] = [
                {"match": {"onboard_activities": activities}},
                {"match": {"kids_excursions": activities}}
            ]
        
        response = opensearch_client.search(index="cruises", body=query_body)
        
        results = []
        for hit in response['hits']['hits']:
            cruise = hit['_source']
            cruise['relevance_score'] = hit['_score']
            results.append(cruise)
        
        return results
        
    except Exception as e:
        print(f"❌ Budget filter error: {e}")
        return []


def search_by_destination(destination: str) -> list:
    """Search cruises by destination with semantic matching"""
    
    try:
        query_embedding = openai_client.embeddings.create(
            input=[destination],
            model="text-embedding-3-small"
        ).data[0].embedding
        
        query_body = {
            "size": 5,
            "query": {
                "bool": {
                    "must": [{"match": {"kids_friendly": True}}],
                    "should": [
                        {"match": {"destination": destination}},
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
        
        response = opensearch_client.search(index="cruises", body=query_body)
        
        results = []
        for hit in response['hits']['hits']:
            cruise = hit['_source']
            cruise['relevance_score'] = hit['_score']
            results.append(cruise)
        
        return results
        
    except Exception as e:
        print(f"❌ Destination search error: {e}")
        return []


# ============================================================================
# AGENT LOGIC WITH OPENAI
# ============================================================================

def agent_response(user_query: str) -> str:
    """
    Use OpenAI to intelligently respond to cruise queries
    by first searching OpenSearch and then generating a response.
    """
    
    # Step 1: Determine search type and parameters
    analysis_prompt = f"""
You are a cruise recommendation assistant. Analyze this user query and determine:
1. What type of search to perform (hybrid, budget, destination, or general)
2. Extract any specific parameters (season, budget, destination, activities)

User query: "{user_query}"

Respond in JSON format:
{{
    "search_type": "hybrid|budget|destination|general",
    "search_query": "...",
    "season": "spring|summer|fall|winter|null",
    "max_price": number or null,
    "destination": "...|null",
    "activities": "...|null"
}}
"""
    
    # Get analysis
    analysis_response = openai_client.chat.completions.create(
        model="gpt-4o",
        messages=[{"role": "user", "content": analysis_prompt}],
        temperature=0.3
    )
    
    try:
        analysis = json.loads(analysis_response.choices[0].message.content)
    except:
        analysis = {
            "search_type": "hybrid",
            "search_query": user_query,
            "season": None,
            "max_price": None,
            "destination": None
        }
    
    # Step 2: Perform appropriate search
    cruises = []
    search_type = analysis.get("search_type", "hybrid")
    
    if search_type == "budget" and analysis.get("max_price"):
        cruises = filter_cruises_by_budget(
            max_price=analysis["max_price"],
            activities=analysis.get("activities")
        )
    elif search_type == "destination" and analysis.get("destination"):
        cruises = search_by_destination(analysis["destination"])
    else:
        cruises = hybrid_search_cruises(
            search_query=analysis.get("search_query", user_query),
            season=analysis.get("season"),
            kids_friendly=True
        )
    
    # Step 3: Format cruises for context
    cruise_context = ""
    if cruises:
        cruise_context = "Found the following family-friendly cruises:\n\n"
        for i, cruise in enumerate(cruises, 1):
            cruise_context += f"{i}. {cruise.get('cruise_name', 'Unknown')}\n"
            cruise_context += f"   - Destination: {cruise.get('destination', 'N/A')}\n"
            cruise_context += f"   - Price: ${cruise.get('price_per_person', 'N/A')}/person\n"
            cruise_context += f"   - Season: {cruise.get('season', 'N/A')}\n"
            cruise_context += f"   - Kids Activities: {cruise.get('kids_excursions', 'N/A')}\n"
            cruise_context += f"   - Description: {cruise.get('description', 'N/A')}\n\n"
    else:
        cruise_context = "No cruises found matching the criteria."
    
    # Step 4: Generate response using OpenAI
    response_prompt = f"""
You are a helpful cruise recommendation assistant specializing in family-friendly vacations.

User Query: "{user_query}"

{cruise_context}

Based on the search results above, provide a friendly and helpful response to the user.
If cruises were found, highlight the best options and explain why they match the user's needs.
If no cruises were found, offer suggestions for alternative searches.
Keep the response concise but informative (3-5 sentences).
"""
    
    final_response = openai_client.chat.completions.create(
        model="gpt-4o",
        messages=[{"role": "user", "content": response_prompt}],
        temperature=0.7
    )
    
    return final_response.choices[0].message.content


# ============================================================================
# INTERACTIVE LOOP
# ============================================================================

def main():
    print("""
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

Type 'quit' or 'exit' to end the conversation.

""")
    
    while True:
        try:
            user_input = input("👤 You: ").strip()
            
            if not user_input:
                continue
            
            if user_input.lower() in ['quit', 'exit']:
                print("\n👋 Thank you for using Cruise Recommendation Agent! Bon voyage! 🌊")
                break
            
            print("\n⏳ Searching for the best cruises for you...")
            response = agent_response(user_input)
            print(f"\n🚢 Agent: {response}\n")
            
        except KeyboardInterrupt:
            print("\n\n👋 Goodbye!")
            break
        except Exception as e:
            print(f"❌ Error: {e}")
            print("Please try again.\n")


if __name__ == "__main__":
    main()
