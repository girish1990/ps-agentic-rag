#!/usr/bin/env python3
"""
Verification script to check if all components are properly set up
Run this AFTER following QUICKSTART.md steps 1-5
"""

import os
import sys
from pathlib import Path
from dotenv import load_dotenv

def check_environment():
    """Check if .env file exists and has required keys"""
    print("\n📋 Checking Environment Setup...")
    print("─" * 60)
    
    env_file = Path(".env")
    if not env_file.exists():
        print("❌ .env file not found!")
        print("   Create it with: cat > .env << 'EOF'")
        print("   OPENAI_API_KEY=sk-...")
        print("   ... (see QUICKSTART.md)")
        return False
    
    load_dotenv()
    
    required_keys = [
        "OPENAI_API_KEY",
        "OPENSEARCH_HOST",
        "OPENSEARCH_PORT",
        "OPENSEARCH_USER",
        "OPENSEARCH_PASSWORD"
    ]
    
    missing = []
    for key in required_keys:
        value = os.getenv(key)
        if not value:
            missing.append(key)
            print(f"❌ {key} not set")
        else:
            # Hide sensitive values
            if "KEY" in key or "PASSWORD" in key:
                print(f"✅ {key} = ***")
            else:
                print(f"✅ {key} = {value}")
    
    return len(missing) == 0

def check_packages():
    """Check if required Python packages are installed"""
    print("\n📦 Checking Python Packages...")
    print("─" * 60)
    
    required = {
        "opensearchpy": "OpenSearch client",
        "openai": "OpenAI API client",
        "strands": "Strands Agent framework",
        "psycopg2": "PostgreSQL adapter",
        "pgvector": "pgvector support",
        "dotenv": "Environment variables"
    }
    
    missing = []
    for package, description in required.items():
        try:
            __import__(package)
            print(f"✅ {package:<15} - {description}")
        except ImportError:
            missing.append(package)
            print(f"❌ {package:<15} - {description} [NOT FOUND]")
    
    if missing:
        print(f"\n❌ Missing packages: {', '.join(missing)}")
        print("   Run: pip install -r requirements.txt")
        return False
    
    return True

def check_opensearch_connection():
    """Check if OpenSearch is running and accessible"""
    print("\n🔌 Checking OpenSearch Connection...")
    print("─" * 60)
    
    try:
        from opensearchpy import OpenSearch
        
        client = OpenSearch(
            hosts=[{
                'host': os.getenv("OPENSEARCH_HOST", "localhost"),
                'port': int(os.getenv("OPENSEARCH_PORT", 9200))
            }],
            http_auth=(
                os.getenv("OPENSEARCH_USER", "admin"),
                os.getenv("OPENSEARCH_PASSWORD", "Admin@123")
            ),
            use_ssl=os.getenv("OPENSEARCH_USE_SSL", "true").lower() == "true",
            verify_certs=os.getenv("OPENSEARCH_VERIFY_CERTS", "false").lower() == "true",
            timeout=5
        )
        
        info = client.info()
        version = info['version']['number']
        print(f"✅ OpenSearch connection successful")
        print(f"   Version: {version}")
        
        # Check if cruises index exists
        indices = client.indices.get_alias(index="*")
        if "cruises" in indices:
            print(f"✅ 'cruises' index exists")
            
            # Count documents
            count = client.count(index="cruises")
            num_docs = count['count']
            print(f"   Documents in index: {num_docs}")
            
            if num_docs == 0:
                print("   ⚠️  Index is empty! Run: python ingest_cruise_data.py")
                return False
        else:
            print(f"❌ 'cruises' index not found")
            print("   Run: python init_opensearch.py && python ingest_cruise_data.py")
            return False
        
        return True
        
    except Exception as e:
        print(f"❌ OpenSearch connection failed: {str(e)}")
        print("   Is OpenSearch running? Try: docker-compose up -d")
        return False

def check_openai_api():
    """Check if OpenAI API key is valid"""
    print("\n🤖 Checking OpenAI API...")
    print("─" * 60)
    
    try:
        from openai import OpenAI
        
        api_key = os.getenv("OPENAI_API_KEY")
        if not api_key or api_key.startswith("sk-"):
            client = OpenAI(api_key=api_key)
            
            # Try to create a simple embedding
            response = client.embeddings.create(
                input="test",
                model="text-embedding-3-small"
            )
            
            embedding = response.data[0].embedding
            print(f"✅ OpenAI API connection successful")
            print(f"   Embedding test successful")
            print(f"   Dimensions: {len(embedding)} (expected 1536)")
            
            return len(embedding) == 1536
        else:
            print(f"❌ Invalid OpenAI API key format")
            print(f"   Expected: sk-...")
            print(f"   Got: {api_key[:10]}...")
            return False
            
    except Exception as e:
        print(f"❌ OpenAI API error: {str(e)}")
        if "401" in str(e):
            print("   Invalid or expired API key")
        elif "RateLimitError" in str(e):
            print("   Rate limit exceeded (too many requests)")
        else:
            print("   Check your API key at: https://platform.openai.com/api-keys")
        return False

def check_postgres():
    """Check PostgreSQL/pgvector connection"""
    print("\n💾 Checking PostgreSQL/pgvector...")
    print("─" * 60)
    
    try:
        import psycopg2
        
        conn = psycopg2.connect(
            host=os.getenv("POSTGRES_HOST", "localhost"),
            port=int(os.getenv("POSTGRES_PORT", 5433)),
            database=os.getenv("POSTGRES_DB", "vectors_db"),
            user=os.getenv("POSTGRES_USER", "admin"),
            password=os.getenv("POSTGRES_PASSWORD", "password123"),
            timeout=5
        )
        
        cur = conn.cursor()
        
        # Check if pgvector extension exists
        cur.execute("""
            SELECT extname FROM pg_extension WHERE extname = 'vector'
        """)
        has_pgvector = cur.fetchone() is not None
        
        if has_pgvector:
            print(f"✅ PostgreSQL/pgvector connection successful")
            print(f"   pgvector extension enabled")
            
            # Check if tables exist
            cur.execute("""
                SELECT table_name FROM information_schema.tables 
                WHERE table_schema = 'public'
            """)
            tables = [row[0] for row in cur.fetchall()]
            print(f"   Tables: {', '.join(tables) if tables else 'None yet'}")
        else:
            print(f"⚠️  PostgreSQL connected but pgvector not enabled")
            print(f"   Run: python init_db.py")
        
        conn.close()
        return True
        
    except Exception as e:
        print(f"❌ PostgreSQL connection failed: {str(e)}")
        print("   Is PostgreSQL running? Try: docker-compose up -d")
        return False

def print_summary(results):
    """Print summary of all checks"""
    print("\n" + "=" * 60)
    print("📊 VERIFICATION SUMMARY")
    print("=" * 60)
    
    checks = [
        ("Environment Setup", results[0]),
        ("Python Packages", results[1]),
        ("OpenSearch Connection", results[2]),
        ("OpenAI API", results[3]),
        ("PostgreSQL/pgvector", results[4])
    ]
    
    passed = sum(1 for _, result in checks if result)
    total = len(checks)
    
    for name, result in checks:
        status = "✅ PASS" if result else "❌ FAIL"
        print(f"{status:10} - {name}")
    
    print("=" * 60)
    print(f"Overall: {passed}/{total} checks passed")
    
    if passed == total:
        print("\n🎉 All checks passed! You're ready to run:")
        print("   python agent_opensearch.py")
        print("\nTry this query:")
        print('   "Show me cruises in spring with kids friendly excursions"')
    elif passed >= 3:
        print("\n⚠️  Some components need setup. See details above.")
    else:
        print("\n❌ Major issues detected. See QUICKSTART.md for setup help.")
    
    return passed == total

def main():
    """Run all verification checks"""
    print("\n" + "╔" + "=" * 58 + "╗")
    print("║  🚢 CRUISE RECOMMENDATION RAG - SETUP VERIFICATION 🚢   ║")
    print("╚" + "=" * 58 + "╝")
    print("\nThis script verifies all components are properly configured.")
    print("Run this AFTER completing QUICKSTART.md steps 1-5")
    
    # Run all checks
    results = [
        check_environment(),
        check_packages(),
        check_opensearch_connection(),
        check_openai_api(),
        check_postgres()
    ]
    
    # Print summary
    all_pass = print_summary(results)
    
    sys.exit(0 if all_pass else 1)

if __name__ == "__main__":
    main()
