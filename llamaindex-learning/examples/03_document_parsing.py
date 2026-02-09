"""
03_document_parsing.py

Learn how to parse and structure documents before indexing.
This transforms raw documents into chunks/nodes optimized for retrieval.

Key Concepts:
- Node creation and chunking strategies
- Metadata enrichment
- Text preprocessing
- Token counting and cost estimation
"""

import os
from dotenv import load_dotenv
from pathlib import Path
import tiktoken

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
# IMPORTING PARSING COMPONENTS
# ============================================================================
from llama_index.core import SimpleDirectoryReader
from llama_index.core.node_parser import SimpleNodeParser, SentenceSplitter
from llama_index.core.schema import BaseNode

print("="*60)
print("DOCUMENT PARSING & STRUCTURING")
print("="*60)

# ============================================================================
# STEP 1: Load Raw Documents
# ============================================================================
print("\n1️⃣  Loading Raw Documents")
print("-" * 60)

data_dir = Path(__file__).parent.parent / "data"
documents = SimpleDirectoryReader(input_dir=str(data_dir), required_exts=[".txt"]).load_data()

print(f"✅ Loaded {len(documents)} documents")
for doc in documents:
    content_length = len(doc.get_content())
    print(f"   - {doc.metadata['file_name']}: {content_length} characters")

# ============================================================================
# STEP 2: Understand Node Parser
# ============================================================================
print("\n2️⃣  Parse Documents into Nodes")
print("-" * 60)

# Create a node parser with custom settings
parser = SimpleNodeParser.from_defaults(
    chunk_size=512,        # Size of each chunk
    chunk_overlap=20,      # Overlap between chunks for context
    separator="\n",        # Split on newlines first
)

# Parse documents into nodes
nodes = parser.get_nodes_from_documents(documents)

print(f"✅ Created {len(nodes)} nodes from {len(documents)} documents")
print(f"\nNode Distribution:")
for i, node in enumerate(nodes[:3], 1):
    print(f"   Node {i}:")
    print(f"      - Length: {len(node.get_content())} chars")
    print(f"      - Preview: {node.get_content()[:80]}...")

# ============================================================================
# STEP 3: Sentence-Based Splitting
# ============================================================================
print("\n3️⃣  Sentence-Based Node Splitting")
print("-" * 60)

# Sentence splitter is better for semantic boundaries
sentence_splitter = SentenceSplitter(
    chunk_size=512,
    chunk_overlap=20,
    separator=".",  # Split on sentences
)

sentence_nodes = sentence_splitter.get_nodes_from_documents(documents)

print(f"✅ Created {len(sentence_nodes)} nodes using sentence splitting")
print(f"   Comparison:")
print(f"      - Simple split: {len(nodes)} nodes")
print(f"      - Sentence split: {len(sentence_nodes)} nodes")

# ============================================================================
# STEP 4: Node Structure Analysis
# ============================================================================
print("\n4️⃣  Node Structure Analysis")
print("-" * 60)

if nodes:
    first_node = nodes[0]
    print(f"Node Attributes:")
    print(f"   - Content: {len(first_node.get_content())} chars")
    print(f"   - Metadata: {first_node.metadata}")
    print(f"   - ID: {first_node.node_id}")
    print(f"   - Document ID: {first_node.ref_doc_id}")

# ============================================================================
# STEP 5: Token Counting and Cost Estimation
# ============================================================================
print("\n5️⃣  Token Counting & Cost Estimation")
print("-" * 60)

def count_tokens(text: str) -> int:
    """Count tokens in text using OpenAI's tokenizer"""
    encoding = tiktoken.encoding_for_model("gpt-3.5-turbo")
    return len(encoding.encode(text))

# Calculate tokens for all nodes
total_tokens = 0
node_tokens = []

for node in nodes:
    tokens = count_tokens(node.get_content())
    total_tokens += tokens
    node_tokens.append(tokens)

# Estimate costs (as of Jan 2024, GPT-3.5-turbo: $0.0005 per 1K tokens)
embedding_cost = (total_tokens / 1000) * 0.0001  # text-embedding-ada-002
completion_cost = (total_tokens / 1000) * 0.0015  # Rough estimate for queries

print(f"✅ Token Analysis:")
print(f"   - Total tokens across all nodes: {total_tokens:,}")
print(f"   - Average tokens per node: {sum(node_tokens) / len(node_tokens):.0f}")
print(f"   - Min tokens in a node: {min(node_tokens)}")
print(f"   - Max tokens in a node: {max(node_tokens)}")
print(f"\nEstimated Costs:")
print(f"   - Embedding cost: ${embedding_cost:.4f}")
print(f"   - Query cost (rough): ${completion_cost:.4f}")

# ============================================================================
# STEP 6: Metadata Enrichment
# ============================================================================
print("\n6️⃣  Metadata Enrichment")
print("-" * 60)

# Add custom metadata to nodes
for i, node in enumerate(nodes):
    # Extract key information from content
    content = node.get_content()
    
    # Add custom metadata
    node.metadata.update({
        "node_index": i,
        "chunk_size": len(content),
        "token_count": count_tokens(content),
        "is_primary": i < 3,  # Mark first few as primary
    })

print(f"✅ Enriched {len(nodes)} nodes with metadata")
print(f"   Example metadata from first node:")
print(f"   {nodes[0].metadata}")

# ============================================================================
# STEP 7: Node Filtering and Selection
# ============================================================================
print("\n7️⃣  Node Filtering")
print("-" * 60)

# Filter nodes by size
large_nodes = [n for n in nodes if len(n.get_content()) > 400]
small_nodes = [n for n in nodes if len(n.get_content()) <= 400]

print(f"✅ Node Distribution by Size:")
print(f"   - Large nodes (>400 chars): {len(large_nodes)}")
print(f"   - Small nodes (≤400 chars): {len(small_nodes)}")

# ============================================================================
# STEP 8: Document Chunking Strategies
# ============================================================================
print("\n8️⃣  Chunking Strategies Comparison")
print("-" * 60)

strategies = f"""
Different strategies for different use cases:

1. **Fixed Size Chunks** (What we've been using)
   - Pros: Simple, consistent, predictable
   - Cons: May break semantic units
   - Use: General purpose RAG

2. **Sentence-Based** (What we showed earlier)
   - Pros: Respects semantic boundaries
   - Cons: Variable chunk sizes
   - Use: Document summarization, Q&A

3. **Paragraph-Based**
   - Pros: Natural text boundaries
   - Cons: May be too large/small
   - Use: Long-form content

4. **Semantic Chunking**
   - Pros: Optimized for meaning
   - Cons: More complex, slower
   - Use: Deep analysis tasks

5. **Hierarchical Chunking**
   - Pros: Multiple granularity levels
   - Cons: More complex indexing
   - Use: Multi-scale retrieval
"""

print(strategies)

# ============================================================================
# BEST PRACTICES
# ============================================================================
print("\n📋 BEST PRACTICES FOR DOCUMENT PARSING")
print("-" * 60)

best_practices = """
1. **Choose Appropriate Chunk Size**
   - Too small: Loses context, more nodes to index
   - Too large: Harder to retrieve precise information
   - Sweet spot: 200-800 tokens depending on use case

2. **Use Chunk Overlap**
   - Prevents information loss at boundaries
   - 20-50 token overlap is typical
   - Helps with continuity in retrieval

3. **Respect Document Structure**
   - Use separators that match content structure
   - Preserve headers and structure information
   - Keep related content together

4. **Include Relevant Metadata**
   - Source document, date, category
   - Position in original document
   - Content summary or keywords

5. **Monitor Costs**
   - Token counts affect embedding and query costs
   - Balance quality with cost efficiency
   - Consider caching for repeated queries

6. **Test Different Strategies**
   - Same data may need different chunking for different tasks
   - Experiment with chunk size and overlap
   - Measure retrieval quality
"""

print(best_practices)

# ============================================================================
# CHALLENGE
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Create 5 different node parsers with different chunk sizes
2. Compare the number of nodes created with each strategy
3. Find the optimal chunk size for your use case
4. Create a histogram of node sizes
5. Calculate total cost for embedding all nodes

This parsing step is critical for retrieval quality!
""")

if __name__ == "__main__":
    print("\n✅ Document parsing tutorial complete!")
    print("   Next: Learn about indexing strategies (04_vector_index.py)")
