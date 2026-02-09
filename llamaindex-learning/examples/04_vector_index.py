"""
04_vector_index.py

Learn about Vector Indexes - the most common type for semantic search.
Vector indexes use embeddings to find semantically similar content.

Key Concepts:
- Embeddings: Converting text to numerical vectors
- Vector similarity: Finding similar content
- FAISS and other vector stores
- Index building and saving
"""

import os
from dotenv import load_dotenv
from pathlib import Path

# Load environment
load_dotenv()
openai_api_key = os.getenv("OPENAI_API_KEY")

# Configure LlamaIndex
from llama_index.core import Settings
from llama_index.llms.openai import OpenAI
from llama_index.embeddings.openai import OpenAIEmbedding

Settings.llm = OpenAI(model="gpt-3.5-turbo", api_key=openai_api_key)
Settings.embed_model = OpenAIEmbedding(model="text-embedding-ada-002", api_key=openai_api_key)

# ============================================================================
# IMPORTING INDEXING COMPONENTS
# ============================================================================
from llama_index.core import SimpleDirectoryReader, VectorStoreIndex, StorageContext, load_index_from_storage
from llama_index.core.node_parser import SimpleNodeParser

print("="*60)
print("VECTOR INDEX: SEMANTIC SEARCH")
print("="*60)

# ============================================================================
# STEP 1: Load and Parse Documents
# ============================================================================
print("\n1️⃣  Loading and Parsing Documents")
print("-" * 60)

data_dir = Path(__file__).parent.parent / "data"

# Load documents
documents = SimpleDirectoryReader(input_dir=str(data_dir), required_exts=[".txt"]).load_data()
print(f"✅ Loaded {len(documents)} documents")

# Parse into nodes
parser = SimpleNodeParser.from_defaults(chunk_size=512, chunk_overlap=20)
nodes = parser.get_nodes_from_documents(documents)
print(f"✅ Parsed into {len(nodes)} nodes")

# ============================================================================
# STEP 2: Create Vector Index
# ============================================================================
print("\n2️⃣  Creating Vector Index")
print("-" * 60)

# Create the vector index
# This will:
# 1. Generate embeddings for each node (calls OpenAI API)
# 2. Store embeddings in memory (or in a vector store)
# 3. Build the index structure

print("Creating index... (This calls OpenAI to generate embeddings)")
print("This may take a minute depending on the number of nodes...")

vector_index = VectorStoreIndex(nodes=nodes)

print(f"✅ Vector Index Created!")
print(f"   - Total nodes: {len(nodes)}")
print(f"   - Vector dimension: 1536 (OpenAI embeddings)")
print(f"   - Storage: In-memory")

# ============================================================================
# STEP 3: Understanding Vector Search
# ============================================================================
print("\n3️⃣  How Vector Search Works")
print("-" * 60)

explanation = """
Vector Search Process:

1. **Query Encoding**
   - User's query is converted to a vector using same embedding model
   - Example: "What is AI?" → [0.123, 0.456, -0.789, ...]

2. **Similarity Calculation**
   - Compare query vector with all document vectors
   - Use cosine similarity (or Euclidean distance)
   - Score = how "similar" the vectors are

3. **Ranking**
   - Rank documents by similarity score
   - Return top-k most similar documents

4. **Context Building**
   - Send top documents + query to LLM
   - LLM generates response using retrieved context

Advantages:
- ✓ Semantic understanding (finds meaning, not just keywords)
- ✓ Handles synonyms naturally
- ✓ Finds paraphrased content
- ✓ Fast similarity search

Disadvantages:
- ✗ Requires generating embeddings (API calls, cost)
- ✗ Cannot guarantee exact phrase matching
- ✗ Vector quality depends on embedding model
"""

print(explanation)

# ============================================================================
# STEP 4: Create Query Engine
# ============================================================================
print("\n4️⃣  Create Query Engine from Index")
print("-" * 60)

# The query engine handles the retrieval and generation pipeline
query_engine = vector_index.as_query_engine(
    similarity_top_k=2,  # Return top 2 most similar documents
)

print("✅ Query Engine created!")
print(f"   - Retrieval method: Vector similarity")
print(f"   - Top K results: 2")
print(f"   - Response mode: default (compact)")

# ============================================================================
# STEP 5: Query the Index
# ============================================================================
print("\n5️⃣  Query the Vector Index")
print("-" * 60)

test_queries = [
    "What is machine learning?",
    "Explain RAG systems",
    "How do embeddings work?",
]

for i, query in enumerate(test_queries, 1):
    print(f"\nQuery {i}: \"{query}\"")
    print("-" * 40)
    
    response = query_engine.query(query)
    
    print(f"Response: {str(response)[:300]}...")
    print(f"Source nodes used: {len(response.source_nodes)}")

# ============================================================================
# STEP 6: Inspect Retrieved Nodes
# ============================================================================
print("\n6️⃣  Inspect Retrieved Nodes & Similarity Scores")
print("-" * 60)

query = "What are the applications of AI?"
response = query_engine.query(query)

print(f"Query: \"{query}\"")
print(f"Retrieved {len(response.source_nodes)} nodes:\n")

for i, node in enumerate(response.source_nodes, 1):
    # Calculate similarity score (0 to 1)
    score = node.score if hasattr(node, 'score') else "N/A"
    content_preview = node.get_content()[:150].replace('\n', ' ')
    
    print(f"Node {i}:")
    print(f"   - Similarity Score: {score}")
    print(f"   - Content: {content_preview}...")
    print()

# ============================================================================
# STEP 7: Retriever Interface
# ============================================================================
print("\n7️⃣  Using Retriever Directly")
print("-" * 60)

# The retriever is the component that finds relevant documents
retriever = vector_index.as_retriever(similarity_top_k=3)

query = "Tell me about neural networks"
retrieved_nodes = retriever.retrieve(query)

print(f"Query: \"{query}\"")
print(f"Retrieved {len(retrieved_nodes)} nodes:")

for node in retrieved_nodes:
    preview = node.get_content()[:100].replace('\n', ' ')
    print(f"   - {preview}...")

# ============================================================================
# STEP 8: Saving and Loading Index
# ============================================================================
print("\n8️⃣  Save and Load Index")
print("-" * 60)

# Create a directory to store the index
index_dir = Path(__file__).parent.parent / "indexes" / "vector_index"
index_dir.mkdir(parents=True, exist_ok=True)

# Save the index
try:
    # Note: In-memory index doesn't persist. For production, use persistent vector stores
    print(f"📌 Note: In-memory indexes don't persist to disk")
    print(f"For production use, configure a persistent vector store like:")
    print(f"   - Pinecone")
    print(f"   - Qdrant")
    print(f"   - Weaviate")
    print(f"   - Milvus")
    print(f"   - Chroma")
except Exception as e:
    print(f"Error saving index: {e}")

# ============================================================================
# STEP 9: Performance Metrics
# ============================================================================
print("\n9️⃣  Index Performance Metrics")
print("-" * 60)

# Measure retrieval performance
import time

test_query = "What is the most important concept in AI?"
start_time = time.time()
result = query_engine.query(test_query)
elapsed_time = time.time() - start_time

print(f"Query: \"{test_query}\"")
print(f"Response time: {elapsed_time:.3f} seconds")
print(f"Tokens in response: ~{len(str(result).split())}")

# ============================================================================
# BEST PRACTICES
# ============================================================================
print("\n📋 VECTOR INDEX BEST PRACTICES")
print("-" * 60)

best_practices = """
1. **Embedding Model Selection**
   - OpenAI ada-002: Good for general use, fast
   - OpenAI text-3-large: Better quality, slower
   - Local models: No API costs, but require setup

2. **Chunk Size Optimization**
   - Too small: Loses context
   - Too large: Increases cost, retrieves too much
   - Recommended: 300-800 tokens

3. **Similarity Threshold**
   - Filter results below confidence threshold
   - Prevents low-quality matches
   - Use appropriate top_k

4. **Hybrid Search**
   - Combine vector search with keyword search
   - Better precision and recall
   - Handles both semantic and exact matches

5. **Index Updates**
   - Plan for adding new documents
   - Consider incremental indexing
   - Re-embed when source model changes

6. **Cost Management**
   - Monitor embedding API costs
   - Batch embedding for efficiency
   - Cache popular queries
"""

print(best_practices)

# ============================================================================
# CHALLENGE
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Experiment with different top_k values (1, 3, 5, 10)
2. Compare similarity scores for related queries
3. Try queries about different topics from your documents
4. Measure query latency for different query complexities
5. Create a function to evaluate retrieval quality

This is the foundation of semantic search!
""")

if __name__ == "__main__":
    print("\n✅ Vector Index tutorial complete!")
    print("   Next: Learn about Summary Index (05_summary_index.py)")
