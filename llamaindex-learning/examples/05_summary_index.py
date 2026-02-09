"""
05_summary_index.py

Learn about Summary Index - useful for document summarization and QA.
Summary index processes all documents and generates summaries.

Key Concepts:
- Document summarization
- Summary-based retrieval
- Tree/hierarchical responses
- When to use Summary Index vs Vector Index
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
from llama_index.core import SimpleDirectoryReader, SummaryIndex
from llama_index.core.node_parser import SimpleNodeParser

print("="*60)
print("SUMMARY INDEX: DOCUMENT SUMMARIZATION & QA")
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
# STEP 2: Create Summary Index
# ============================================================================
print("\n2️⃣  Creating Summary Index")
print("-" * 60)

# Summary index uses LLM to read through all documents
# and answer questions by examining all nodes
print("Creating Summary Index...")
print("Note: This uses the LLM to process documents")

summary_index = SummaryIndex(nodes=nodes)

print(f"✅ Summary Index Created!")
print(f"   - Total nodes: {len(nodes)}")
print(f"   - Index type: Summary (LLM-based)")

# ============================================================================
# STEP 3: How Summary Index Works
# ============================================================================
print("\n3️⃣  How Summary Index Works")
print("-" * 60)

explanation = """
Summary Index Process:

1. **Document Processing**
   - Reads through all nodes in sequence
   - LLM processes and understands content
   - No embeddings needed (cheaper!)

2. **Query Processing**
   - LLM examines query against all documents
   - Determines relevant information
   - Generates response from full context

3. **Response Modes**
   - DEFAULT: LLM reads all docs, answers question
   - COMPACT: More concise processing
   - TREE_SUMMARIZE: Builds answer hierarchy

Advantages:
✓ No embedding cost (cheaper for small datasets)
✓ Good for document summarization
✓ Handles full document context
✓ Great for closed-domain QA
✓ No vector dimension limitations

Disadvantages:
✗ Slow for large document collections
✗ Reads all documents for every query
✗ Less scalable than vector index
✗ Uses more tokens (higher cost for large docs)
✗ Cannot quickly find specific information
"""

print(explanation)

# ============================================================================
# STEP 4: Query with Different Response Modes
# ============================================================================
print("\n4️⃣  Query with Different Response Modes")
print("-" * 60)

# DEFAULT mode: Compact summary
query_engine_default = summary_index.as_query_engine(
    response_mode="default"
)

print("\nMode 1: DEFAULT (Standard processing)")
print("-" * 40)
query = "Summarize the main topics discussed"
response = query_engine_default.query(query)
print(f"Query: {query}")
print(f"Response: {str(response)[:400]}...")

# TREE_SUMMARIZE mode: Builds hierarchical summary
query_engine_tree = summary_index.as_query_engine(
    response_mode="tree_summarize"
)

print("\n\nMode 2: TREE_SUMMARIZE (Hierarchical)")
print("-" * 40)
response = query_engine_tree.query(query)
print(f"Query: {query}")
print(f"Response: {str(response)[:400]}...")

# ============================================================================
# STEP 5: Document Summarization
# ============================================================================
print("\n5️⃣  Summarizing Individual Documents")
print("-" * 60)

# Use the query engine to summarize each document
print("Generating summaries for each document:\n")

for i, doc in enumerate(documents, 1):
    query = f"Provide a brief summary of this document in 2-3 sentences"
    response = query_engine_default.query(query)
    
    summary = str(response)[:200]
    print(f"Document {i}: {doc.metadata.get('file_name', 'Unknown')}")
    print(f"   Summary: {summary}...")
    print()

# ============================================================================
# STEP 6: Multi-Step Reasoning
# ============================================================================
print("\n6️⃣  Multi-Step Reasoning Queries")
print("-" * 60)

complex_queries = [
    "What are the main differences between machine learning and deep learning?",
    "How do embeddings and vector indexes relate to RAG systems?",
    "What are the best practices mentioned for optimization?",
]

for query in complex_queries:
    print(f"\nQuery: {query}")
    print("-" * 40)
    response = query_engine_default.query(query)
    print(f"Response: {str(response)[:300]}...")

# ============================================================================
# STEP 7: Comparison with Vector Index
# ============================================================================
print("\n7️⃣  Summary Index vs Vector Index")
print("-" * 60)

comparison = """
╔════════════════════════════════════════════════════════════════╗
║              SUMMARY INDEX vs VECTOR INDEX                      ║
╠════════════════════════════════════════════════════════════════╣
║ Aspect                │ Summary Index      │ Vector Index       ║
├───────────────────────┼────────────────────┼────────────────────┤
║ Speed                 │ Slow (reads all)   │ Fast (similar search)║
║ Scalability           │ Poor (large docs)  │ Excellent          ║
║ Cost                  │ Low (no embed)     │ Medium (embedding) ║
║ Accuracy              │ High (full context)│ High (semantic)    ║
║ Best for              │ Small docs, summaries│ Large doc sets   ║
║ Exact phrase matching │ Good               │ Moderate           ║
║ Semantic understanding│ Good               │ Excellent          ║
╠════════════════════════════════════════════════════════════════╣
║ When to use Summary Index:                                     ║
║   - Small document collections (< 100 docs)                    ║
║   - Need comprehensive summarization                           ║
║   - Budget is tight (no embedding costs)                       ║
║   - Quality matters more than speed                            ║
║                                                                ║
║ When to use Vector Index:                                      ║
║   - Large document collections                                 ║
║   - Need fast retrieval                                        ║
║   - Semantic similarity important                              ║
║   - Scalability requirements high                              ║
╚════════════════════════════════════════════════════════════════╝
"""

print(comparison)

# ============================================================================
# STEP 8: Hybrid Approach
# ============================================================================
print("\n8️⃣  Hybrid Approach: Combine Both Indexes")
print("-" * 60)

# For best results, you might use both:
print("""
Hybrid Strategy:
1. Use Vector Index for initial retrieval
   - Quickly find relevant documents
   - Efficient for large datasets

2. Use Summary Index for reasoning
   - LLM has full context of relevant docs
   - Generates comprehensive answers
   - Better for complex questions

Implementation:
- Retrieve top-k documents with Vector Index
- Summarize/reason over retrieved documents
- Combines speed and quality
""")

# ============================================================================
# STEP 9: Performance Considerations
# ============================================================================
print("\n9️⃣  Performance & Cost Considerations")
print("-" * 60)

print("""
Cost Analysis for different document sizes:

Small Collection (10 docs, 5KB each):
   - Summary Index: $0.05-0.15 per query (reads all)
   - Vector Index: $0.02 setup + $0.01 per query

Medium Collection (100 docs, 5KB each):
   - Summary Index: $0.50-1.50 per query (slow!)
   - Vector Index: $0.20 setup + $0.01 per query (fast!)

Large Collection (1000+ docs):
   - Summary Index: Too slow/expensive (not recommended)
   - Vector Index: $2-5 setup + $0.01 per query (ideal)

Recommendation:
< 50 documents: Summary Index is fine
50-500 documents: Use Vector Index
> 500 documents: Vector Index is essential
""")

# ============================================================================
# BEST PRACTICES
# ============================================================================
print("\n📋 SUMMARY INDEX BEST PRACTICES")
print("-" * 60)

best_practices = """
1. **Use Cases**
   - Document QA for small collections
   - Comprehensive summarization
   - When you want LLM to read everything
   - Budget-constrained scenarios

2. **Query Design**
   - Ask specific questions, not vague queries
   - Be clear about what information you need
   - Consider breaking complex questions into parts

3. **Document Preparation**
   - Ensure documents are well-organized
   - Use clear structure and sections
   - Remove redundant content

4. **Hybrid Strategy**
   - Use Vector Index as primary
   - Fall back to Summary for complex reasoning
   - Combine results from both

5. **Cost Optimization**
   - Monitor query token usage
   - Consider summarizing documents first
   - Cache common summaries
"""

print(best_practices)

# ============================================================================
# CHALLENGE
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Compare response times: Summary vs Vector Index
2. Ask the same query to both indexes, compare answers
3. Measure token usage for different response modes
4. Summarize each document individually
5. Create a summary of all documents combined

Next: Learn about Tree Index for hierarchical retrieval!
""")

if __name__ == "__main__":
    print("\n✅ Summary Index tutorial complete!")
    print("   Next: Learn about Tree Index (06_tree_index.py)")
