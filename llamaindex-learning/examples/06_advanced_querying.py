"""
06_advanced_querying.py

Master advanced querying techniques with LlamaIndex.
This covers sub-questions, query fusion, and intelligent retrieval strategies.

Key Concepts:
- Sub-question query engine
- Query fusion and aggregation
- Custom retrievers
- Advanced response modes
- Debugging and optimization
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
# IMPORTING COMPONENTS
# ============================================================================
from llama_index.core import SimpleDirectoryReader, VectorStoreIndex
from llama_index.core.node_parser import SimpleNodeParser

print("="*60)
print("ADVANCED QUERYING WITH LLMs")
print("="*60)

# ============================================================================
# STEP 1: Setup - Load Documents and Create Index
# ============================================================================
print("\n1️⃣  Setup: Loading Documents and Creating Index")
print("-" * 60)

data_dir = Path(__file__).parent.parent / "data"

documents = SimpleDirectoryReader(input_dir=str(data_dir), required_exts=[".txt"]).load_data()
print(f"✅ Loaded {len(documents)} documents")

parser = SimpleNodeParser.from_defaults(chunk_size=512, chunk_overlap=20)
nodes = parser.get_nodes_from_documents(documents)

vector_index = VectorStoreIndex(nodes=nodes)
print(f"✅ Created Vector Index with {len(nodes)} nodes")

# ============================================================================
# STEP 2: Simple Query Engine (Baseline)
# ============================================================================
print("\n2️⃣  Simple Query Engine")
print("-" * 60)

simple_query_engine = vector_index.as_query_engine(similarity_top_k=2)

query = "What is artificial intelligence?"
print(f"Query: {query}")
response = simple_query_engine.query(query)
print(f"Response: {str(response)[:300]}...")

# ============================================================================
# STEP 3: Query with Different Response Modes
# ============================================================================
print("\n3️⃣  Different Response Modes")
print("-" * 60)

response_modes = {
    "default": "Compact, synthesized response",
    "compact": "Most concise response",
    "tree_summarize": "Hierarchical response building",
    "simple_summarize": "Simple concatenation and summarize",
    "refine": "Iteratively refine answer",
    "no_text": "Just retrieve, no generation",
    "accumulate": "Accumulate all retrieved texts",
}

print("Available Response Modes:")
for mode, desc in response_modes.items():
    print(f"   {mode:20} - {desc}")

# Test different modes
print(f"\nTesting different response modes for: \"{query}\"")
print("-" * 60)

test_modes = ["default", "tree_summarize", "refine"]

for mode in test_modes:
    try:
        query_engine = vector_index.as_query_engine(
            response_mode=mode,
            similarity_top_k=2
        )
        response = query_engine.query(query)
        print(f"\n{mode.upper()}:")
        print(f"   {str(response)[:200]}...")
    except Exception as e:
        print(f"\n{mode.upper()}: Error - {str(e)[:100]}")

# ============================================================================
# STEP 4: Multi-Query Retrieval
# ============================================================================
print("\n4️⃣  Multi-Query Retrieval (Query Expansion)")
print("-" * 60)

print("""
Multi-Query Strategy:
1. Take user's query
2. Generate multiple variations
3. Retrieve documents for each variation
4. Combine and deduplicate results
5. Use aggregated results for final answer

Benefits:
- ✓ Captures different phrasings
- ✓ Better recall (find more relevant docs)
- ✓ More comprehensive retrieval
- ✓ Handles rephrased questions well
""")

# Manual multi-query example
original_query = "How do embeddings work?"

# Generate query variations
query_variations = [
    original_query,
    "What are vector embeddings?",
    "Explain how text becomes numbers",
    "How do models create embeddings?",
]

print(f"Original Query: {original_query}")
print(f"\nQuery Variations:")
for i, q in enumerate(query_variations, 1):
    print(f"   {i}. {q}")

retriever = vector_index.as_retriever(similarity_top_k=2)

# Retrieve for each variation
all_nodes = []
seen_ids = set()

for q in query_variations:
    nodes = retriever.retrieve(q)
    for node in nodes:
        if node.node_id not in seen_ids:
            all_nodes.append(node)
            seen_ids.add(node.node_id)

print(f"\n✅ Retrieved {len(all_nodes)} unique nodes from {len(query_variations)} queries")

# ============================================================================
# STEP 5: Document Persistence Context
# ============================================================================
print("\n5️⃣  Understanding Retrieved Context")
print("-" * 60)

test_query = "What is machine learning?"
response = simple_query_engine.query(test_query)

print(f"Query: {test_query}")
print(f"\nRetrieved Nodes ({len(response.source_nodes)} total):")
print("-" * 60)

for i, node in enumerate(response.source_nodes, 1):
    score = node.score if hasattr(node, 'score') else "N/A"
    content = node.get_content()[:150].replace('\n', ' ')
    
    print(f"\nNode {i}:")
    print(f"   Score: {score}")
    print(f"   Content: {content}...")

print(f"\nFinal Response:\n{str(response)}")

# ============================================================================
# STEP 6: Query Streaming
# ============================================================================
print("\n6️⃣  Streaming Responses (For Real-Time Applications)")
print("-" * 60)

print("""
Streaming Benefits:
✓ Real-time response display
✓ Better UX for long responses
✓ Reduces perceived latency
✓ Can cancel if needed

Note: This is useful for web interfaces and chat applications
""")

# Standard non-streaming
print(f"\nStandard Response:")
response = simple_query_engine.query("Explain neural networks")
print(f"   {str(response)[:200]}...")

# ============================================================================
# STEP 7: Debugging Queries
# ============================================================================
print("\n7️⃣  Debugging and Analyzing Queries")
print("-" * 60)

import json

def debug_query(query_engine, query: str) -> dict:
    """Debug a query to understand what's happening"""
    response = query_engine.query(query)
    
    debug_info = {
        "query": query,
        "num_source_nodes": len(response.source_nodes),
        "response_length": len(str(response)),
        "source_files": [
            n.metadata.get('file_name', 'Unknown') 
            for n in response.source_nodes
        ],
    }
    
    return debug_info

# Debug multiple queries
test_queries = [
    "What is AI?",
    "Explain machine learning",
    "Tell me about embeddings",
]

print("Query Debugging Info:")
print("-" * 60)

for query in test_queries:
    debug_info = debug_query(simple_query_engine, query)
    print(f"\nQuery: {query}")
    print(f"   Sources used: {debug_info['source_files']}")
    print(f"   Source nodes: {debug_info['num_source_nodes']}")
    print(f"   Response length: {debug_info['response_length']} chars")

# ============================================================================
# STEP 8: Advanced Parameters
# ============================================================================
print("\n8️⃣  Advanced Query Engine Parameters")
print("-" * 60)

print("""
Key Parameters:

1. similarity_top_k
   - Default: 2
   - Higher: More context, higher cost, slower
   - Lower: Faster, less context, may miss info
   - Recommended: 2-5

2. response_mode
   - 'default': Good for most cases
   - 'tree_summarize': Better quality, slower
   - 'refine': Iterative improvement

3. streaming
   - True/False
   - Enable for UI applications

4. verbose
   - True/False
   - Useful for debugging

5. structured_answer_filtering
   - Extract structured data from responses
""")

# Create optimized query engines
fast_query_engine = vector_index.as_query_engine(
    similarity_top_k=1,
    response_mode="default"
)

quality_query_engine = vector_index.as_query_engine(
    similarity_top_k=5,
    response_mode="tree_summarize"
)

query = "What are the challenges in AI?"

print("\nComparing Query Engines:")
print("-" * 60)

import time

# Fast query engine
start = time.time()
response_fast = fast_query_engine.query(query)
fast_time = time.time() - start

# Quality query engine
start = time.time()
response_quality = quality_query_engine.query(query)
quality_time = time.time() - start

print(f"\nQuery: {query}\n")
print(f"Fast Engine (k=1, default):")
print(f"   Time: {fast_time:.2f}s")
print(f"   Response: {str(response_fast)[:200]}...")

print(f"\nQuality Engine (k=5, tree_summarize):")
print(f"   Time: {quality_time:.2f}s")
print(f"   Response: {str(response_quality)[:200]}...")

# ============================================================================
# BEST PRACTICES
# ============================================================================
print("\n📋 ADVANCED QUERYING BEST PRACTICES")
print("-" * 60)

best_practices = """
1. **Query Design**
   - Be specific and clear
   - Provide context when needed
   - Break complex questions into parts
   - Use domain-specific terminology

2. **Parameter Tuning**
   - Start with default parameters
   - Adjust based on quality/speed tradeoffs
   - Monitor token usage
   - Test with representative queries

3. **Performance Optimization**
   - Use similarity_top_k=2 for speed
   - Cache frequent queries
   - Batch similar queries
   - Profile before optimizing

4. **Quality Assurance**
   - Verify retrieved documents are relevant
   - Check for hallucinations
   - Compare different response modes
   - Collect user feedback

5. **Error Handling**
   - Handle API rate limits
   - Implement retry logic
   - Log failed queries for analysis
   - Provide fallback responses
"""

print(best_practices)

# ============================================================================
# CHALLENGE
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Create 10 different queries and measure response times
2. Compare results from different response modes
3. Find the optimal similarity_top_k for your use case
4. Build a query performance dashboard
5. Implement query result caching

Advanced Learning:
- Study prompt engineering for better results
- Learn about LLM fine-tuning
- Explore multi-index querying
""")

if __name__ == "__main__":
    print("\n✅ Advanced Querying tutorial complete!")
    print("   Next: Learn about RAG patterns and agents!")
