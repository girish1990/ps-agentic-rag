import psycopg2

# Connect to your local Docker DB
conn = psycopg2.connect(
    host="localhost",
    port=5433,
    database="vectors_db",
    user="admin",
    password="password123"
)
conn.autocommit = True

def setup_schema():
    cur = conn.cursor()
    
    # 1. Enable pgvector extension
    print("🔌 Enabling pgvector extension...")
    cur.execute("CREATE EXTENSION IF NOT EXISTS vector;")
    
    # 2. Create the table
    # We use 1536 dimensions because OpenAI's text-embedding-3-small uses 1536
    print("🏗️ Creating 'knowledge_base' table...")
    cur.execute("""
        CREATE TABLE IF NOT EXISTS knowledge_base (
            id SERIAL PRIMARY KEY,
            content TEXT,
            metadata JSONB,
            embedding vector(1536)
        );
    """)
    
    # 3. Create an HNSW index for fast search (Crucial for performance)
    print("⚡ Creating HNSW index...")
    cur.execute("""
        CREATE INDEX IF NOT EXISTS kb_embedding_idx 
        ON knowledge_base 
        USING hnsw (embedding vector_cosine_ops);
    """)
    
    print("✅ Database ready!")

if __name__ == "__main__":
    setup_schema()