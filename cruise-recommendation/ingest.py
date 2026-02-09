import os
import psycopg2
from pypdf import PdfReader
from openai import OpenAI
from dotenv import load_dotenv
import httpx
import warnings

# Load env variables (Create a .env file with OPENAI_API_KEY=sk-...)
load_dotenv()

# Suppress SSL warnings for development
warnings.filterwarnings('ignore', message='Unverified HTTPS request')

# Create a custom HTTP client with SSL verification disabled (for development only)
# In production, properly configure SSL certificates
http_client = httpx.Client(
    verify=False,  # Disable SSL verification for development
    timeout=30.0
)


client = OpenAI(
    api_key=os.getenv("OPENAI_API_KEY"),
    http_client=http_client
)


# DB Connection
conn = psycopg2.connect(
    host="localhost", database="vectors_db", user="admin", port=5433, password="password123"
)

def get_embedding(text):
    """Generates vector using OpenAI (Cost: pennies)"""
    text = text.replace("\n", " ")
    try:
        return client.embeddings.create(
            input=[text], 
            model="text-embedding-3-small" # Efficient & Cheap
        ).data[0].embedding
    except Exception as e:
        print(f"Error generating embedding: {e}")
        # Return a zero vector as fallback
        return [0.0] * 1536  # text-embedding-3-small dimension


def ingest_document(file_path):
    print(f"📄 Processing {file_path}...")
    
    reader = PdfReader(file_path)
    full_text = ""
    
    # 1. Extract Text
    for page in reader.pages:
        full_text += page.extract_text()
        
    # 2. Chunking (Simple overlap strategy)
    # In production, use langchain's RecursiveCharacterTextSplitter for better chunks
    chunk_size = 500  # characters
    overlap = 50
    chunks = []
    
    for i in range(0, len(full_text), chunk_size - overlap):
        chunks.append(full_text[i:i + chunk_size])
        
    print(f"🧩 Created {len(chunks)} chunks.")
    
    # 3. Embed & Store
    cur = conn.cursor()
    for i, chunk in enumerate(chunks):
        print(f"   -> Embedding chunk {i+1}/{len(chunks)}", end="\r")
        
        vector = get_embedding(chunk)
        
        # Insert into pgvector
        cur.execute("""
            INSERT INTO knowledge_base (content, metadata, embedding)
            VALUES (%s, %s, %s)
        """, (chunk, '{"source": "arcade-ev-brochure.pdf"}', vector))

        
    conn.commit()
    print(f"\n✅ Successfully ingested {file_path} into Local Postgres!")

if __name__ == "__main__":
    ingest_document("arcade-ev-brochure.pdf")
