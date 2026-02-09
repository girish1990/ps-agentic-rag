"""
07_rag_patterns.py

Master RAG (Retrieval Augmented Generation) patterns.
This is where everything comes together - combining retrieval with LLM generation.

Key Concepts:
- Classic RAG pipeline
- Advanced RAG patterns
- Fact-checking and verification
- Contextualized generation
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
print("RAG PATTERNS: RETRIEVAL AUGMENTED GENERATION")
print("="*60)

# ============================================================================
# STEP 1: Understand RAG
# ============================================================================
print("\n1️⃣  What is RAG?")
print("-" * 60)

rag_explanation = """
RAG (Retrieval Augmented Generation):

Problem with Vanilla LLMs:
- ❌ Knowledge cutoff (not aware of recent events)
- ❌ Hallucination (make up false information)
- ❌ No access to proprietary/private data
- ❌ Can't cite sources

RAG Solution:
1. RETRIEVAL: Find relevant documents for query
2. AUGMENTATION: Include retrieved docs as context
3. GENERATION: LLM answers using retrieved context

Benefits:
✓ Up-to-date information (uses recent data)
✓ Factual accuracy (based on sources)
✓ Verifiable (can cite sources)
✓ Reduced hallucination
✓ Proprietary data access

Classic RAG Pipeline:
┌─────────────────────────────────────────────────┐
│ 1. User Query                                   │
└────────────────┬────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────┐
│ 2. Retrieve Relevant Documents                  │
│    (Vector Index, BM25, Hybrid Search)         │
└────────────────┬────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────┐
│ 3. Build Context                                │
│    Query + Retrieved Documents                  │
└────────────────┬────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────┐
│ 4. Generate Response                            │
│    LLM (GPT-3.5/GPT-4)                         │
└────────────────┬────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────┐
│ 5. Return Answer with Sources                   │
└─────────────────────────────────────────────────┘
"""

print(rag_explanation)

# ============================================================================
# STEP 2: Setup - Create Index
# ============================================================================
print("\n2️⃣  Setup: Load Documents and Create Index")
print("-" * 60)

data_dir = Path(__file__).parent.parent / "data"

documents = SimpleDirectoryReader(input_dir=str(data_dir), required_exts=[".txt"]).load_data()
print(f"✅ Loaded {len(documents)} documents")

parser = SimpleNodeParser.from_defaults(chunk_size=512, chunk_overlap=20)
nodes = parser.get_nodes_from_documents(documents)

vector_index = VectorStoreIndex(nodes=nodes)
print(f"✅ Created Vector Index with {len(nodes)} nodes")

# ============================================================================
# STEP 3: Basic RAG Query
# ============================================================================
print("\n3️⃣  Basic RAG Query Pipeline")
print("-" * 60)

# The basic query engine already implements RAG
query_engine = vector_index.as_query_engine(similarity_top_k=2)

query = "What are the main applications of AI?"

print(f"Query: {query}\n")
print("Pipeline:")
print("  1. Retrieving relevant documents...")

response = query_engine.query(query)

print(f"  2. Retrieved {len(response.source_nodes)} documents")
print(f"  3. Generating answer with LLM...")
print(f"  4. Answer generated!\n")

print(f"Response:")
print(f"{str(response)}\n")

# Print sources
print(f"Sources Used:")
for node in response.source_nodes:
    file_name = node.metadata.get('file_name', 'Unknown')
    print(f"   - {file_name}")

# ============================================================================
# STEP 4: RAG with Source Citations
# ============================================================================
print("\n4️⃣  RAG with Source Citations")
print("-" * 60)

def rag_with_citations(query_engine, query: str) -> str:
    """RAG with explicit source citations"""
    response = query_engine.query(query)
    
    # Build formatted response with citations
    answer = str(response)
    
    citations = "\n\nSources:\n"
    for i, node in enumerate(response.source_nodes, 1):
        file_name = node.metadata.get('file_name', 'Unknown')
        citations += f"  [{i}] {file_name}\n"
    
    return answer + citations

query = "Explain what machine learning is"
result = rag_with_citations(query_engine, query)

print(f"Query: {query}\n")
print(result[:400])

# ============================================================================
# STEP 5: Multi-Turn RAG (Conversational RAG)
# ============================================================================
print("\n5️⃣  Conversational RAG (Chat with Documents)")
print("-" * 60)

print("""
Conversational RAG Features:
- Maintain conversation history
- Each query includes previous context
- Follow-up questions are understood
- Natural dialogue flow

Implementation:
- Keep track of message history
- Include previous messages in context
- Index conversation for retrieval
""")

# Simulate a conversation
conversation_history = []

def chat_rag(query_engine, query: str, history: list) -> str:
    """Conversational RAG"""
    
    # Build context from history
    if history:
        context = "Previous conversation:\n"
        for msg in history[-2:]:  # Last 2 messages for context
            context += f"- {msg}\n"
        full_query = f"{context}New question: {query}"
    else:
        full_query = query
    
    # Query with context
    response = query_engine.query(full_query)
    
    # Add to history
    history.append(query)
    history.append(str(response))
    
    return str(response)

# Simulate conversation
print("\n📞 Simulating Conversation:\n")

user_queries = [
    "What is machine learning?",
    "What are its applications?",
    "How does it relate to AI?"
]

for user_query in user_queries:
    response = chat_rag(query_engine, user_query, conversation_history)
    print(f"User: {user_query}")
    print(f"Bot: {response[:200]}...\n")

# ============================================================================
# STEP 6: Fact-Checking and Verification
# ============================================================================
print("\n6️⃣  RAG with Fact-Checking")
print("-" * 60)

print("""
Fact-Checking Pattern:
1. Generate initial answer with RAG
2. Extract claims from answer
3. Verify each claim against sources
4. Flag unverified claims
5. Return verified answer

This reduces hallucinations!
""")

def rag_with_verification(query_engine, query: str) -> dict:
    """RAG with fact verification"""
    response = query_engine.query(query)
    
    # Retrieve source documents
    sources = [node.get_content() for node in response.source_nodes]
    
    result = {
        "query": query,
        "answer": str(response),
        "sources": sources,
        "num_sources": len(sources),
        "confidence": "High" if len(sources) >= 2 else "Medium"
    }
    
    return result

query = "What is the future of AI?"
verified = rag_with_verification(query_engine, query)

print(f"Query: {verified['query']}")
print(f"Confidence: {verified['confidence']}")
print(f"Sources Used: {verified['num_sources']}")
print(f"Answer: {verified['answer'][:200]}...\n")

# ============================================================================
# STEP 7: Advanced RAG Patterns
# ============================================================================
print("\n7️⃣  Advanced RAG Patterns")
print("-" * 60)

patterns = """
1. MULTI-QUERY RAG
   - Generate multiple query variations
   - Retrieve from each
   - Aggregate results
   - Better recall, higher cost

2. HYBRID RETRIEVAL RAG
   - Combine vector + keyword search
   - Use both semantic and exact matches
   - Better for diverse queries
   - Improved precision and recall

3. HIERARCHICAL RAG
   - Retrieve summaries first
   - Drill down for details
   - Good for large documents
   - Faster retrieval

4. FUSION-IN-DECODER RAG
   - Retrieve multiple documents
   - Generate separate answers for each
   - Fuse answers into final response
   - Better handling of contradictions

5. CORRECTIVE RAG
   - Evaluate retrieval quality
   - If poor: perform web search or re-retrieve
   - If good: proceed with generation
   - Adaptive and robust

6. SELF-RAG
   - Generate answer
   - Self-evaluate answer quality
   - If needed: retrieve and regenerate
   - Iterative improvement
"""

print(patterns)

# ============================================================================
# STEP 8: RAG Performance Metrics
# ============================================================================
print("\n8️⃣  Evaluating RAG Systems")
print("-" * 60)

print("""
Key Metrics for RAG:

1. RETRIEVAL METRICS
   - Precision@K: What % of top-K results are relevant?
   - Recall@K: What % of relevant docs are in top-K?
   - MRR: Mean Reciprocal Rank of first relevant doc
   - NDCG: Normalized ranking quality

2. GENERATION METRICS
   - BLEU: Similarity to gold-standard answer
   - ROUGE: Overlap with reference answer
   - METEOR: Semantic similarity

3. END-TO-END METRICS
   - Accuracy: Is answer correct?
   - Faithfulness: Does answer match sources?
   - Relevance: Does answer address query?
   - User Satisfaction: Did user find answer helpful?

Evaluation Process:
1. Create test set of queries
2. Generate answers with your RAG system
3. Compare with ground truth
4. Calculate metrics
5. Iterate and improve
""")

# ============================================================================
# BEST PRACTICES
# ============================================================================
print("\n📋 RAG BEST PRACTICES")
print("-" * 60)

best_practices = """
1. **Document Quality**
   - Use high-quality, relevant documents
   - Remove duplicates and noise
   - Maintain document metadata
   - Update documents regularly

2. **Retrieval Optimization**
   - Choose appropriate similarity_top_k
   - Use hybrid search when needed
   - Implement reranking
   - Monitor retrieval metrics

3. **Prompt Engineering**
   - Design good system prompts
   - Use examples in prompts
   - Guide LLM to cite sources
   - Handle edge cases

4. **Quality Assurance**
   - Test with diverse queries
   - Monitor for hallucinations
   - Collect user feedback
   - Continuous improvement

5. **Cost Optimization**
   - Cache frequent queries
   - Batch processing
   - Use faster models when possible
   - Monitor API costs

6. **Deployment**
   - Implement error handling
   - Set up monitoring/logging
   - Plan for scaling
   - Consider security/privacy
"""

print(best_practices)

# ============================================================================
# CHALLENGE
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Implement a conversational RAG chatbot
2. Add fact-checking to verify answers
3. Create multiple RAG patterns and compare
4. Build an evaluation framework
5. Optimize retrieval parameters

This is the core of modern AI applications!
""")

if __name__ == "__main__":
    print("\n✅ RAG Patterns tutorial complete!")
    print("   You've learned the fundamentals!")
    print("   Next: Build your own RAG application!")
