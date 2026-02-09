import os
import asyncio
from openai import OpenAI
from strands import Agent, tool
from strands.models import OpenAIModel  # Import OpenAI model wrapper
import psycopg2
from dotenv import load_dotenv 

load_dotenv()

# 1. Define the Tool the Agent can use
@tool
def query_pdf_knowledge(search_query: str) -> str:
    """
    Search the vector database for information from the uploaded PDFs. 
    Use this whenever the user asks about document content.
    """
    client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))
    
    # Embed the user's question
    query_vector = client.embeddings.create(
        input=[search_query], 
        model="text-embedding-3-small"
    ).data[0].embedding
    
    # Search Postgres using Cosine Similarity (<=>)
    conn = psycopg2.connect(
        host="127.0.0.1", port=5433, 
        database="vectors_db", user="admin", password="password123"
    )
    cur = conn.cursor()
    cur.execute("""
        SELECT content FROM knowledge_base 
        ORDER BY embedding <=> %s::vector 
        LIMIT 3;
    """, (query_vector,))
    rows = cur.fetchall()
    cur.close()
    conn.close()
    
    return "\n---\n".join([row[0] for row in rows])

# 2. Initialize the Agent with OpenAI model
my_agent = Agent(
    model=OpenAIModel(
        model_id="gpt-4o",
        api_key=os.getenv("OPENAI_API_KEY")
    ),
    tools=[query_pdf_knowledge],
    system_prompt="""You are a helpful assistant. Use the 'query_pdf_knowledge' tool 
    to find facts before answering. If the information isn't in the tool's 
    results, say you don't know.""",
    name="Document-Researcher"
)

# 3. Interactive Loop
async def main():
    print("🤖 Agent is ready! (Type 'quit' to exit)")
    
    while True:
        user_input = input("You: ")
        if user_input.lower() == 'quit': 
            break
        
        # Use invoke_async to get the response
        response = await my_agent.invoke_async(prompt=user_input)
        
        print(f"\nAgent: {response}\n")

if __name__ == "__main__":
    asyncio.run(main())