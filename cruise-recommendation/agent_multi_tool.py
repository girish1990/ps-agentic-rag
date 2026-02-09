"""
Multi-tool Cruise RAG Agent using Direct OpenAI (Strands-compatible pattern)

This agent demonstrates the multi-tool pattern that Strands framework uses:
1. Define tools that the LLM can invoke
2. Execute tools based on LLM decisions
3. Return results for LLM to generate final response

This is a production-ready implementation that can be easily adapted to Strands.
Works with OpenAI GPT-4o and text-embedding-3-small.
"""

import json
import logging
import time
from typing import Optional
from datetime import datetime
from opensearchpy import OpenSearch
from openai import OpenAI

# ============================================================================
# CONFIGURATION
# ============================================================================

# OpenSearch connection (local with self-signed cert)
ES_HOST = "localhost"
ES_PORT = 9200
ES_INDEX = "cruises"

# OpenAI configuration
OPENAI_MODEL = "gpt-4o"
EMBEDDING_MODEL = "text-embedding-3-small"

# Setup logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)-8s - %(message)s",
    handlers=[
        logging.StreamHandler(),
        logging.FileHandler("/tmp/multi_tool_agent.log"),
    ],
)
logger = logging.getLogger(__name__)

# Initialize clients
opensearch_client = OpenSearch(
    hosts=[{"host": ES_HOST, "port": ES_PORT}],
    http_auth=("admin", "admin"),
    use_ssl=False,
    verify_certs=False,
    ssl_show_warn=False,
)

openai_client = OpenAI()

# ============================================================================
# TOOL DEFINITIONS (What the LLM can do)
# ============================================================================

TOOLS = [
    {
        "type": "function",
        "function": {
            "name": "search_cruises_by_keyword",
            "description": "Search for cruises by keywords like destination, activities, or features. Use this for keyword-based searches.",
            "parameters": {
                "type": "object",
                "properties": {
                    "query": {
                        "type": "string",
                        "description": "Search keywords (e.g., 'Caribbean', 'kids friendly', 'snorkeling')",
                    },
                    "kids_friendly_only": {
                        "type": "boolean",
                        "description": "Filter to only family-friendly cruises",
                        "default": True,
                    },
                },
                "required": ["query"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "search_cruises_by_budget",
            "description": "Find cruises within a specific price range. Use this for budget-constrained searches.",
            "parameters": {
                "type": "object",
                "properties": {
                    "min_price": {
                        "type": "number",
                        "description": "Minimum price per person in USD",
                    },
                    "max_price": {
                        "type": "number",
                        "description": "Maximum price per person in USD",
                    },
                    "destination": {
                        "type": "string",
                        "description": "Optional: specific destination to filter by",
                    },
                },
                "required": ["min_price", "max_price"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "search_cruises_by_season",
            "description": "Find cruises available in a specific season. Use this for seasonal searches.",
            "parameters": {
                "type": "object",
                "properties": {
                    "season": {
                        "type": "string",
                        "enum": ["spring", "summer", "fall", "winter"],
                        "description": "Season to search for",
                    },
                    "feature": {
                        "type": "string",
                        "description": "Optional: specific feature to look for (e.g., 'water activities')",
                    },
                },
                "required": ["season"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "get_cruise_details",
            "description": "Get detailed information about a specific cruise including amenities, activities, and pricing.",
            "parameters": {
                "type": "object",
                "properties": {
                    "cruise_name": {
                        "type": "string",
                        "description": "Full name of the cruise line and journey",
                    },
                },
                "required": ["cruise_name"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "compare_cruises",
            "description": "Compare multiple cruises side-by-side to help users choose the best option.",
            "parameters": {
                "type": "object",
                "properties": {
                    "cruise_names": {
                        "type": "array",
                        "items": {"type": "string"},
                        "description": "List of cruise names to compare",
                    },
                    "comparison_criteria": {
                        "type": "array",
                        "items": {"type": "string"},
                        "description": "What to compare: price, amenities, activities, destinations",
                    },
                },
                "required": ["cruise_names", "comparison_criteria"],
            },
        },
    },
]

# ============================================================================
# TOOL IMPLEMENTATIONS
# ============================================================================


def search_cruises_by_keyword(query: str, kids_friendly_only: bool = True) -> dict:
    """Search for cruises using keyword-based hybrid search (BM25 + Vector)."""
    logger.info(f"🔍 Searching by keyword: '{query}' (kids_friendly={kids_friendly_only})")

    # Generate embedding for semantic search
    embedding = openai_client.embeddings.create(
        input=[query], model=EMBEDDING_MODEL
    ).data[0].embedding

    # Build hybrid search query
    must_clauses = []
    if kids_friendly_only:
        must_clauses.append({"match": {"kids_friendly": True}})

    search_body = {
        "size": 5,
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
    try:
        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []
        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            results.append(
                {
                    "cruise_name": source.get("cruise_name"),
                    "destination": source.get("destination"),
                    "price": source.get("price_per_person"),
                    "kids_excursions": source.get("kids_excursions"),
                    "relevance_score": hit.get("_score", 0),
                }
            )

        logger.info(f"✅ Found {len(results)} cruises")
        return {
            "success": True,
            "count": len(results),
            "cruises": results,
            "search_type": "keyword_hybrid",
        }
    except Exception as e:
        logger.error(f"❌ Search failed: {e}")
        return {"success": False, "error": str(e)}


def search_cruises_by_budget(
    min_price: float, max_price: float, destination: Optional[str] = None
) -> dict:
    """Search for cruises within a price range."""
    logger.info(
        f"💰 Searching by budget: ${min_price}-${max_price}" +
        (f" in {destination}" if destination else "")
    )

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
        "size": 5,
        "query": {"bool": {"must": must_clauses}},
        "sort": [{"price_per_person": {"order": "asc"}}],
    }

    try:
        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []
        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            results.append(
                {
                    "cruise_name": source.get("cruise_name"),
                    "destination": source.get("destination"),
                    "price": source.get("price_per_person"),
                    "kids_friendly": source.get("kids_friendly"),
                }
            )

        logger.info(f"✅ Found {len(results)} cruises in budget")
        return {
            "success": True,
            "count": len(results),
            "cruises": results,
            "search_type": "budget",
        }
    except Exception as e:
        logger.error(f"❌ Budget search failed: {e}")
        return {"success": False, "error": str(e)}


def search_cruises_by_season(season: str, feature: Optional[str] = None) -> dict:
    """Search for cruises available in a specific season."""
    logger.info(f"🌤️  Searching {season} cruises" +
                (f" with {feature}" if feature else ""))

    must_clauses = [{"match": {"season": season}}]

    if feature:
        must_clauses.append({"match": {"onboard_activities": feature}})

    search_body = {
        "size": 5,
        "query": {"bool": {"must": must_clauses}},
    }

    try:
        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        results = []
        for hit in response["hits"]["hits"]:
            source = hit["_source"]
            results.append(
                {
                    "cruise_name": source.get("cruise_name"),
                    "season": source.get("season"),
                    "destination": source.get("destination"),
                    "price": source.get("price_per_person"),
                    "activities": source.get("onboard_activities"),
                }
            )

        logger.info(f"✅ Found {len(results)} {season} cruises")
        return {
            "success": True,
            "count": len(results),
            "season": season,
            "cruises": results,
            "search_type": "seasonal",
        }
    except Exception as e:
        logger.error(f"❌ Seasonal search failed: {e}")
        return {"success": False, "error": str(e)}


def get_cruise_details(cruise_name: str) -> dict:
    """Get detailed information about a specific cruise."""
    logger.info(f"📋 Getting details for: {cruise_name}")

    search_body = {
        "query": {"match": {"cruise_name": {"query": cruise_name, "fuzziness": "AUTO"}}}
    }

    try:
        response = opensearch_client.search(index=ES_INDEX, body=search_body)
        if response["hits"]["hits"]:
            cruise = response["hits"]["hits"][0]["_source"]
            return {
                "success": True,
                "cruise_name": cruise.get("cruise_name"),
                "destination": cruise.get("destination"),
                "price": cruise.get("price_per_person"),
                "season": cruise.get("season"),
                "kids_friendly": cruise.get("kids_friendly"),
                "kids_excursions": cruise.get("kids_excursions"),
                "onboard_activities": cruise.get("onboard_activities"),
                "description": cruise.get("description"),
            }
        else:
            return {"success": False, "error": f"Cruise '{cruise_name}' not found"}
    except Exception as e:
        logger.error(f"❌ Detail lookup failed: {e}")
        return {"success": False, "error": str(e)}


def compare_cruises(cruise_names: list, comparison_criteria: list) -> dict:
    """Compare multiple cruises side-by-side."""
    logger.info(f"📊 Comparing {len(cruise_names)} cruises on: {comparison_criteria}")

    comparison = {
        "cruises": [],
        "criteria": comparison_criteria,
        "recommendation": None,
    }

    for cruise_name in cruise_names:
        details = get_cruise_details(cruise_name)
        if details["success"]:
            comparison["cruises"].append(details)

    if comparison["cruises"]:
        # Simple recommendation: best value (price vs family-friendly features)
        best_value = min(
            comparison["cruises"],
            key=lambda x: x["price"] if x["price"] else float("inf"),
        )
        comparison["recommendation"] = (
            f"{best_value['cruise_name']} offers best value at ${best_value['price']}"
        )

    logger.info(f"✅ Comparison complete")
    return {"success": True, "comparison": comparison}


# ============================================================================
# TOOL EXECUTOR
# ============================================================================


def execute_tool(tool_name: str, tool_input: dict) -> dict:
    """Execute the requested tool and return results."""
    logger.info(f"⚙️  Executing tool: {tool_name}")

    if tool_name == "search_cruises_by_keyword":
        return search_cruises_by_keyword(**tool_input)
    elif tool_name == "search_cruises_by_budget":
        return search_cruises_by_budget(**tool_input)
    elif tool_name == "search_cruises_by_season":
        return search_cruises_by_season(**tool_input)
    elif tool_name == "get_cruise_details":
        return get_cruise_details(**tool_input)
    elif tool_name == "compare_cruises":
        return compare_cruises(**tool_input)
    else:
        return {"success": False, "error": f"Unknown tool: {tool_name}"}


# ============================================================================
# MULTI-TOOL AGENT
# ============================================================================


def multi_tool_agent(user_query: str) -> str:
    """
    Multi-tool agent that:
    1. Takes user query
    2. Decides which tools to use
    3. Executes tools
    4. Generates final response
    """
    logger.info(f"\n{'='*80}")
    logger.info(f"📨 User Query: {user_query}")
    logger.info(f"{'='*80}")

    messages = [
        {
            "role": "system",
            "content": """You are a helpful cruise recommendation assistant with access to tools.
Your goal is to help users find the perfect cruise vacation by using the available tools.

When a user asks a question:
1. Analyze what they're looking for (budget? season? features?)
2. Use the most appropriate tools to search
3. Provide personalized recommendations based on results

Be conversational and helpful. Explain your reasoning for recommendations.""",
        },
        {"role": "user", "content": user_query},
    ]

    # Call LLM with tools
    logger.info("🔄 Calling LLM with tool definitions...")
    response = openai_client.chat.completions.create(
        model=OPENAI_MODEL,
        messages=messages,
        tools=TOOLS,
        tool_choice="auto",
    )

    # Process tool calls in a loop
    iteration = 0
    while response.choices[0].finish_reason == "tool_calls":
        iteration += 1
        logger.info(f"\n📍 Tool Call Iteration {iteration}")

        # Execute all tool calls from this response
        tool_results = []
        for tool_call in response.choices[0].message.tool_calls:
            tool_name = tool_call.function.name
            tool_input = json.loads(tool_call.function.arguments)

            logger.info(f"  ├─ Tool: {tool_name}")
            logger.info(f"  └─ Input: {tool_input}")

            # Execute tool
            result = execute_tool(tool_name, tool_input)
            logger.info(f"     Result: {result['success']}")

            tool_results.append(
                {
                    "tool_use_id": tool_call.id,
                    "content": json.dumps(result),
                }
            )

        # Add assistant's tool call to messages
        messages.append({"role": "assistant", "content": response.choices[0].message.content or ""})
        for tool_call in response.choices[0].message.tool_calls:
            messages.append(
                {
                    "role": "assistant",
                    "content": "",
                    "tool_calls": [tool_call],
                }
            )

        # Add tool results back to messages
        messages.append(
            {
                "role": "user",
                "content": [
                    {
                        "type": "tool_result",
                        "tool_use_id": result["tool_use_id"],
                        "content": result["content"],
                    }
                    for result in tool_results
                ],
            }
        )

        # Continue conversation
        logger.info("🔄 Calling LLM again with tool results...")
        response = openai_client.chat.completions.create(
            model=OPENAI_MODEL,
            messages=messages,
            tools=TOOLS,
            tool_choice="auto",
        )

    # Extract final response
    final_response = response.choices[0].message.content
    logger.info(f"\n✅ Final Response Generated")
    logger.info(f"{'='*80}\n")

    return final_response


# ============================================================================
# MAIN
# ============================================================================


def main():
    """Test the multi-tool agent with various user queries."""

    test_queries = [
        "I'm looking for an affordable family cruise under $1500 per person for spring",
        "Show me some Caribbean cruises with water activities and kids-friendly features",
        "What are my options for summer cruises with kids clubs?",
        "Compare the best family cruises within my $2000 budget",
    ]

    for i, query in enumerate(test_queries, 1):
        print(f"\n{'#'*80}")
        print(f"# TEST {i}/{len(test_queries)}")
        print(f"{'#'*80}\n")

        response = multi_tool_agent(query)
        print(f"🤖 Assistant:\n{response}\n")

        if i < len(test_queries):
            time.sleep(2)  # Rate limiting for OpenAI

    logger.info("✅ All tests complete. Check /tmp/multi_tool_agent.log for full trace.")


if __name__ == "__main__":
    main()
