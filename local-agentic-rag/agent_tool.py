from strands import tool
import psycopg2
from openai import OpenAI
import os

# Setup connections
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))
conn = psycopg2.connect(host="localhost", database="vectors_db", user="admin", password="password123")

@tool
def search_knowledge_base(query: str) -> str:
    """
    Searches the local knowledge base for relevant documents.
    Use this tool when the user asks questions about the uploaded PDFs.
    """
    # 1. Embed the query
    query_vec = client.embeddings.create(
        input=[query], model="text-embedding-3-small"
    ).data[0].embedding
    
    # 2. Search Postgres (Cosine Similarity)
    cur = conn.cursor()
    cur.execute("""
        SELECT content 
        FROM knowledge_base 
        ORDER BY embedding <=> %s::vector 
        LIMIT 3;
    """, (query_vec,))
    
    results = cur.fetchall()
    
    # 3. Return combined text to the Agent
    return "\n\n".join([r[0] for r in results])