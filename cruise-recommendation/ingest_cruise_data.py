import os
import json
from datetime import datetime, timedelta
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
ai_client = OpenAI(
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

# Sample cruise data
CRUISE_DATA = [
    {
        "cruise_name": "Disney Magic - Caribbean Adventure",
        "cruise_line": "Disney Cruise Line",
        "ship_name": "Disney Magic",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=30)).isoformat(),
        "duration_days": 7,
        "price_per_person": 2500,
        "capacity": 2700,
        "kids_friendly": True,
        "kids_excursions": "Snorkeling, Beach party, Scuba diving for kids 10+, Pirate adventure",
        "description": "Magical journey through the Caribbean with Disney characters, kids' clubs, and family entertainment. Features relaxation pools and kids water park activities.",
        "itinerary": "Miami → Cayman Islands → Jamaica → Cozumel → Miami",
        "cabin_types": ["Inside", "Oceanview", "Balcony", "Suite"],
        "onboard_activities": "Disney theater shows, Kids club, Aqua park, Adult lounges, Casino",
        "dining_options": "Traditional dining, Buffet, Casual restaurant, Character dining experiences"
    },
    {
        "cruise_name": "Royal Caribbean - Family Blast",
        "cruise_line": "Royal Caribbean",
        "ship_name": "Allure of the Seas",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=45)).isoformat(),
        "duration_days": 7,
        "price_per_person": 1800,
        "capacity": 5400,
        "kids_friendly": True,
        "kids_excursions": "Surfing, Zip-lining, Aqua park with multiple slides, Kids club activities, Adventure climbing",
        "description": "Ultimate family vacation with multiple pools including aqua park with slides and water features. Adventure activities for kids and adults with youth clubs for all ages.",
        "itinerary": "Port Canaveral → Cozumel → Falmouth → Grand Cayman → Port Canaveral",
        "cabin_types": ["Inside", "Oceanview", "Balcony", "Suite"],
        "onboard_activities": "Aqua theater, Kids club, Adventure pools, Dance shows, Mini golf, Arcade",
        "dining_options": "Multiple dining venues, Specialty restaurants, Buffet, Room service"
    },
    {
        "cruise_name": "Carnival - Family Fun in Spring",
        "cruise_line": "Carnival Cruise Line",
        "ship_name": "Carnival Fantasy",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=21)).isoformat(),
        "duration_days": 7,
        "price_per_person": 999,
        "capacity": 2052,
        "kids_friendly": True,
        "kids_excursions": "Snorkeling in Grand Cayman, Beach activities, Kids club, Splash park",
        "description": "Budget-friendly family cruise with extensive kids programs, multiple pools, and fun water splash park. Perfect for families looking for affordable spring vacation.",
        "itinerary": "Galveston → Montego Bay → Grand Cayman → Cozumel → Galveston",
        "cabin_types": ["Inside", "Oceanview", "Balcony"],
        "onboard_activities": "Multiple pools, Kids club, Adult-only pool, Comedy shows, Deck parties",
        "dining_options": "Traditional dining, Buffet, Casual restaurants"
    },
    {
        "cruise_name": "Norwegian - Freestyle Spring Family",
        "cruise_line": "Norwegian Cruise Line",
        "ship_name": "Norwegian Epic",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=35)).isoformat(),
        "duration_days": 7,
        "price_per_person": 1500,
        "capacity": 4100,
        "kids_friendly": True,
        "kids_excursions": "Scuba diving lessons, Aqua park, Rock climbing wall, Kids club with activities",
        "description": "Freestyle cruising allows flexible dining and activities. Features kids club with video game areas, teen clubs, and family-friendly entertainment. Water slides and aqua activities.",
        "itinerary": "Miami → Key West → Jamaica → Cayman Islands → Cozumel → Miami",
        "cabin_types": ["Inside", "Oceanview", "Balcony", "Penthouse"],
        "onboard_activities": "Aqua park with slides, Rock climbing wall, Kids club, Bowling, Theater",
        "dining_options": "Multiple specialty restaurants, Buffet, Casual dining, 24-hour room service"
    },
    {
        "cruise_name": "Princess - Family Explorer",
        "cruise_line": "Princess Cruises",
        "ship_name": "Regal Princess",
        "destination": "Mexico",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=50)).isoformat(),
        "duration_days": 7,
        "price_per_person": 1700,
        "capacity": 3660,
        "kids_friendly": True,
        "kids_excursions": "Snorkeling tours, Beach exploration, Kids club, Water activities at sea",
        "description": "Elegant family cruise to Mexico with kids programs, multiple pools for families, teen clubs, and educational activities. Great for active families.",
        "itinerary": "Los Angeles → Cabo San Lucas → Puerto Vallarta → Mazatlan → Los Angeles",
        "cabin_types": ["Inside", "Oceanview", "Balcony", "Mini Suite", "Suite"],
        "onboard_activities": "Kids club, Teens club, Multiple pools, Theater productions, Enrichment programs",
        "dining_options": "Main dining room, Specialty restaurants, Buffet, Casual venues"
    },
    {
        "cruise_name": "Celebrity - Elegant Family Getaway",
        "cruise_line": "Celebrity Cruises",
        "ship_name": "Celebrity Eclipse",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=40)).isoformat(),
        "duration_days": 7,
        "price_per_person": 2200,
        "capacity": 2850,
        "kids_friendly": True,
        "kids_excursions": "Scuba diving, Snorkeling, Beach clubs, Kids activities",
        "description": "Premium family cruise with high-touch service. Kids enjoy Camp at Sea programs while parents relax. Features upscale dining and enrichment activities for all ages.",
        "itinerary": "Fort Lauderdale → Bermuda → Puerto Rico → St. Thomas → Fort Lauderdale",
        "cabin_types": ["Inside", "Oceanview", "Veranda", "Suite", "Penthouse"],
        "onboard_activities": "Camp at Sea kids program, Solstice class features, Theater shows, Spa",
        "dining_options": "Multiple dining venues, Specialty restaurants, Buffet, Exclusive supper clubs"
    },
    {
        "cruise_name": "Adventure Splash - Summer Family",
        "cruise_line": "Carnival Cruise Line",
        "ship_name": "Carnival Sunrise",
        "destination": "Caribbean",
        "season": "summer",
        "departure_date": (datetime.now() + timedelta(days=120)).isoformat(),
        "duration_days": 7,
        "price_per_person": 1200,
        "capacity": 2124,
        "kids_friendly": True,
        "kids_excursions": "Splash park, Snorkeling, Island exploration, Kids club",
        "description": "Summer vacation favorite with massive splash park, waterslides, and kids activities. Budget-friendly option for families.",
        "itinerary": "Galveston → Belize City → Cozumel → Galveston",
        "cabin_types": ["Inside", "Oceanview", "Balcony"],
        "onboard_activities": "Splash park, Multiple pools, Kids club, Live entertainment",
        "dining_options": "Buffet, Traditional dining, Casual restaurants"
    },
    {
        "cruise_name": "Luxury Family - Premium Spring",
        "cruise_line": "Cunard",
        "ship_name": "Queen Mary 2",
        "destination": "Caribbean",
        "season": "spring",
        "departure_date": (datetime.now() + timedelta(days=60)).isoformat(),
        "duration_days": 10,
        "price_per_person": 4500,
        "capacity": 2715,
        "kids_friendly": True,
        "kids_excursions": "Formal dining with kids, Theater performances, Ocean activities",
        "description": "Ultra-premium family experience with educational programs, theater, and fine dining. Queens Grill Kids program available.",
        "itinerary": "New York → Bermuda → Caribbean islands → New York",
        "cabin_types": ["Inside", "Oceanview", "Balcony", "Suite", "Grand Suite"],
        "onboard_activities": "Theater, Dance classes, Educational seminars, Multiple pools",
        "dining_options": "Britannia Restaurant, Queens Grill, Specialty restaurants, Fine dining"
    }
]

def get_embedding(text: str) -> list:
    """Generate embedding using OpenAI"""
    text = text.replace("\n", " ")
    embedding = ai_client.embeddings.create(
        input=[text],
        model="text-embedding-3-small"
    ).data[0].embedding
    return embedding

def ingest_cruise_data():
    """Ingest cruise data to OpenSearch and pgvector"""
    
    print("📝 Starting cruise data ingestion...")
    index_name = "cruises"
    
    # Prepare pgvector table
    pg_cur = pg_conn.cursor()
    pg_cur.execute("""
        CREATE TABLE IF NOT EXISTS cruise_data (
            id SERIAL PRIMARY KEY,
            cruise_id VARCHAR(50),
            cruise_name TEXT,
            destination TEXT,
            description TEXT,
            description_vector vector(1536),
            metadata JSONB,
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)
    pg_conn.commit()
    
    # Ingest each cruise
    for idx, cruise in enumerate(CRUISE_DATA):
        print(f"\n🚢 Processing cruise {idx + 1}/{len(CRUISE_DATA)}: {cruise['cruise_name']}")
        
        # Generate embedding for description
        description = cruise['description']
        vector = get_embedding(description)
        
        # Prepare document for OpenSearch
        cruise_id = f"cruise_{idx + 1:03d}"
        
        doc = {
            "cruise_id": cruise_id,
            "cruise_name": cruise["cruise_name"],
            "description": cruise["description"],
            "destination": cruise["destination"],
            "itinerary": cruise["itinerary"],
            "kids_excursions": cruise["kids_excursions"],
            "kids_friendly": cruise["kids_friendly"],
            "description_vector": vector,
            "departure_date": cruise["departure_date"],
            "duration_days": cruise["duration_days"],
            "price_per_person": cruise["price_per_person"],
            "cruise_line": cruise["cruise_line"],
            "ship_name": cruise["ship_name"],
            "capacity": cruise["capacity"],
            "season": cruise["season"],
            "cabin_types": cruise["cabin_types"],
            "onboard_activities": cruise["onboard_activities"],
            "dining_options": cruise["dining_options"],
            "created_at": datetime.now().isoformat()
        }
        
        # Index to OpenSearch
        try:
            response = opensearch_client.index(
                index=index_name,
                id=cruise_id,
                body=doc
            )
            print(f"   ✅ Indexed to OpenSearch")
        except Exception as e:
            print(f"   ❌ OpenSearch error: {e}")
        
        # Backup to pgvector
        try:
            pg_cur.execute("""
                INSERT INTO cruise_data (cruise_id, cruise_name, destination, description, description_vector, metadata)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (
                cruise_id,
                cruise["cruise_name"],
                cruise["destination"],
                cruise["description"],
                vector,
                json.dumps(cruise)
            ))
            pg_conn.commit()
            print(f"   ✅ Stored in pgvector")
        except Exception as e:
            print(f"   ❌ pgvector error: {e}")
    
    # Refresh OpenSearch index
    try:
        opensearch_client.indices.refresh(index=index_name)
        print(f"\n✅ Refreshed OpenSearch index")
    except Exception as e:
        print(f"❌ Refresh error: {e}")
    
    # Close connections
    pg_cur.close()
    pg_conn.close()
    
    print("\n" + "="*60)
    print(f"✅ Data ingestion complete!")
    print(f"   📊 Total cruises indexed: {len(CRUISE_DATA)}")
    print(f"   🔍 OpenSearch index: '{index_name}'")
    print(f"   💾 pgvector backup: 'cruise_data' table")
    print("="*60)

if __name__ == "__main__":
    ingest_cruise_data()
