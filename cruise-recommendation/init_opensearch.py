import os
import json
from opensearchpy import OpenSearch
from dotenv import load_dotenv

load_dotenv()

# OpenSearch Connection
client = OpenSearch(
    hosts=[{
        'host': os.getenv("OPENSEARCH_HOST", "localhost"),
        'port': int(os.getenv("OPENSEARCH_PORT", 9200))
    }],
    http_auth=(
        os.getenv("OPENSEARCH_USER", "admin"),
        os.getenv("OPENSEARCH_PASSWORD", "Admin@123")
    ),
    # use_ssl=os.getenv("OPENSEARCH_USE_SSL", "true").lower() == "true",
    # verify_certs=os.getenv("OPENSEARCH_VERIFY_CERTS", "false").lower() == "true",
    use_ssl=False,  # CHANGE: Set to False since OpenSearch is running on HTTP
    verify_certs=False,  # CHANGE: No cert verification needed for HTTP
    timeout=30,
    max_retries=3,
    retry_on_timeout=True
)

def setup_opensearch_index():
    """Initialize OpenSearch index with hybrid search capabilities"""
    
    index_name = "cruises"
    
    # Delete existing index if it exists
    try:
        client.indices.delete(index=index_name)
        print(f"🗑️  Deleted existing '{index_name}' index")
    except:
        pass
    
    # Create index with hybrid search mapping
    index_body = {
        "settings": {
            "index": {
                "number_of_shards": 1,
                "number_of_replicas": 0,
                "knn": True,
                "knn.algo_param.ef_construction": 128,
                "knn.algo_param.m": 16
            },
            "analysis": {
                "analyzer": {
                    "cruise_analyzer": {
                        "type": "standard",
                        "stopwords": "_english_"
                    }
                }
            }
        },
        "mappings": {
            "properties": {
                # Identifiers
                "cruise_id": {"type": "keyword"},
                
                # Text fields (for BM25 search)
                "cruise_name": {
                    "type": "text",
                    "analyzer": "cruise_analyzer",
                    "fields": {
                        "keyword": {"type": "keyword"}
                    }
                },
                "description": {
                    "type": "text",
                    "analyzer": "cruise_analyzer"
                },
                "destination": {
                    "type": "text",
                    "analyzer": "cruise_analyzer",
                    "fields": {
                        "keyword": {"type": "keyword"}
                    }
                },
                "itinerary": {
                    "type": "text",
                    "analyzer": "cruise_analyzer"
                },
                
                # Kids activities (searchable)
                "kids_excursions": {
                    "type": "text",
                    "analyzer": "cruise_analyzer"
                },
                "kids_friendly": {
                    "type": "boolean"
                },
                
                # Vector field (for semantic search)
                "description_vector": {
                    "type": "knn_vector",
                    "dimension": 1536,  # OpenAI embedding dimension
                    "method": {
                        "name": "hnsw",
                        "space_type": "cosinesimil",
                        "engine": "nmslib",
                        "parameters": {
                            "ef_construction": 128,
                            "m": 16
                        }
                    }
                },
                
                # Metadata for filtering
                "departure_date": {"type": "date"},
                "duration_days": {"type": "integer"},
                "price_per_person": {"type": "float"},
                "cruise_line": {
                    "type": "keyword"
                },
                "ship_name": {
                    "type": "keyword"
                },
                "capacity": {"type": "integer"},
                "season": {
                    "type": "keyword"  # spring, summer, fall, winter
                },
                "cabin_types": {
                    "type": "keyword"
                },
                "onboard_activities": {
                    "type": "text",
                    "analyzer": "cruise_analyzer"
                },
                "dining_options": {
                    "type": "text",
                    "analyzer": "cruise_analyzer"
                },
                
                # Metadata
                "created_at": {"type": "date"},
                "metadata": {"type": "object", "enabled": False}
            }
        }
    }
    
    # Create the index
    response = client.indices.create(
        index=index_name,
        body=index_body
    )
    
    print(f"✅ Created OpenSearch index '{index_name}'")
    print(f"   - Type: knn_vector with HNSW algorithm")
    print(f"   - Dimension: 1536 (OpenAI embeddings)")
    print(f"   - Distance: Cosine similarity")
    print(f"   - BM25 enabled for keyword search")
    
    return index_name

def verify_opensearch_connection():
    """Verify connection to OpenSearch"""
    try:
        info = client.info()
        print(f"✅ Connected to OpenSearch")
        print(f"   Version: {info['version']['number']}")
        return True
    except Exception as e:
        print(f"❌ Failed to connect to OpenSearch: {e}")
        return False

if __name__ == "__main__":
    print("🔌 Initializing OpenSearch...")
    
    if verify_opensearch_connection():
        setup_opensearch_index()
        print("\n✅ OpenSearch initialization complete!")
    else:
        print("\n❌ Please ensure OpenSearch is running:")
        print("   docker-compose up -d")
