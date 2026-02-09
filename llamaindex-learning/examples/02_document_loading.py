"""
02_document_loading.py

Learn how to load documents from various sources into LlamaIndex.
This is the first step in the data ingestion pipeline.

Key Concepts:
- SimpleDirectoryReader: Load files from a directory
- Different document loaders for various formats
- Document metadata and structure
- Error handling and validation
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
# IMPORTING DOCUMENT LOADERS
# ============================================================================
from llama_index.core import SimpleDirectoryReader, Document
from llama_index.core.readers import JSONReader, CSVReader, MarkdownReader

print("="*60)
print("DOCUMENT LOADING EXAMPLES")
print("="*60)

# ============================================================================
# EXAMPLE 1: Load from Directory (Most Common)
# ============================================================================
print("\n1️⃣  Loading Documents from Directory")
print("-" * 60)

data_dir = Path(__file__).parent.parent / "data"

# SimpleDirectoryReader loads all files from a directory
reader = SimpleDirectoryReader(
    input_dir=str(data_dir),
    recursive=True,  # Include subdirectories
    required_exts=[".txt"],  # Only load .txt files
)

documents = reader.load_data()

print(f"✅ Loaded {len(documents)} documents from {data_dir}")
for i, doc in enumerate(documents, 1):
    print(f"   Document {i}: {doc.metadata.get('file_name', 'Unknown')}")
    print(f"              Content length: {len(doc.get_content())} characters")

# ============================================================================
# EXAMPLE 2: Inspect Document Structure
# ============================================================================
print("\n2️⃣  Document Structure")
print("-" * 60)

if documents:
    doc = documents[0]
    print(f"Document Class: {type(doc).__name__}")
    print(f"Metadata Keys: {list(doc.metadata.keys())}")
    print(f"Content Preview (first 200 chars):")
    print(f"   {doc.get_content()[:200]}...")

# ============================================================================
# EXAMPLE 3: Manual Document Creation
# ============================================================================
print("\n3️⃣  Creating Documents Manually")
print("-" * 60)

# Sometimes you might have data from a database or API
# You can create Document objects directly

custom_docs = [
    Document(
        text="Artificial Intelligence is transforming the world.",
        metadata={
            "source": "custom_source",
            "topic": "AI",
            "importance": "high"
        }
    ),
    Document(
        text="Machine Learning models require labeled data.",
        metadata={
            "source": "custom_source",
            "topic": "ML",
            "importance": "medium"
        }
    ),
]

print(f"✅ Created {len(custom_docs)} custom documents")
for i, doc in enumerate(custom_docs, 1):
    print(f"   Doc {i}: {doc.metadata['topic']} - {doc.get_content()[:50]}...")

# ============================================================================
# EXAMPLE 4: Combining Multiple Sources
# ============================================================================
print("\n4️⃣  Combining Documents from Multiple Sources")
print("-" * 60)

# Combine directory-loaded documents with custom documents
all_documents = documents + custom_docs

print(f"✅ Combined documents: {len(all_documents)} total")
print(f"   - From directory: {len(documents)}")
print(f"   - Custom created: {len(custom_docs)}")

# ============================================================================
# EXAMPLE 5: Filtering and Processing Documents
# ============================================================================
print("\n5️⃣  Filtering Documents")
print("-" * 60)

# Filter documents by metadata
important_docs = [
    doc for doc in all_documents 
    if doc.metadata.get("importance") != "low"
]

print(f"✅ Filtered to {len(important_docs)} important documents")

# ============================================================================
# BEST PRACTICES FOR DOCUMENT LOADING
# ============================================================================
print("\n📋 BEST PRACTICES FOR DOCUMENT LOADING")
print("-" * 60)

best_practices = """
1. **File Organization**
   - Organize documents by category/topic in separate folders
   - Use consistent naming conventions
   - Separate training, validation, and test sets

2. **Metadata**
   - Include relevant metadata (source, date, category, etc.)
   - Use metadata for filtering and categorization
   - Keep metadata consistent across documents

3. **Size Management**
   - Be aware of total document size (impacts indexing time/cost)
   - Consider loading documents in batches for large collections
   - Monitor token usage when using LLMs

4. **Data Quality**
   - Clean and preprocess text (remove special characters if needed)
   - Handle encoding issues (use UTF-8)
   - Remove duplicates before indexing

5. **Error Handling**
   - Validate document content before processing
   - Handle missing or corrupted files gracefully
   - Log issues for debugging

6. **Performance**
   - Use file extension filters to load only relevant files
   - Use recursive=False for large flat directories
   - Consider batch loading for very large collections
"""

print(best_practices)

# ============================================================================
# CHALLENGE: Load documents from different file types
# ============================================================================
print("\n🎯 CHALLENGE")
print("-" * 60)
print("""
Try These:
1. Create a new .txt file in the data/ folder
2. Run this script again - it should load the new file
3. Add metadata to the custom_docs
4. Filter documents by specific metadata values
5. Count total characters across all documents

This is the foundation for building RAG systems!
""")

if __name__ == "__main__":
    print("\n✅ Document loading tutorial complete!")
    print("   Next: Learn about document parsing (03_document_parsing.py)")
