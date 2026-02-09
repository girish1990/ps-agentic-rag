# Tutorial 1: Foundations of LlamaIndex

## What is LlamaIndex?

LlamaIndex (formerly GPT Index) is a data framework for building LLM applications. It helps you connect LLMs with your data through:

- **Data Ingestion**: Loading documents from various sources
- **Data Indexing**: Creating efficient indexes for retrieval
- **Querying**: Retrieving relevant information and generating responses
- **Integration**: Seamlessly connecting everything together

## Core Concepts

### 1. Documents
Documents are your raw data - text files, PDFs, web pages, database records, etc.

```python
from llama_index.core import Document

doc = Document(
    text="Your content here",
    metadata={"source": "example", "date": "2024-01-19"}
)
```

### 2. Nodes
Nodes are chunks of documents, optimized for indexing and retrieval. They split large documents into manageable pieces.

```python
from llama_index.core.node_parser import SimpleNodeParser

parser = SimpleNodeParser.from_defaults(
    chunk_size=512,      # Size of each chunk
    chunk_overlap=20     # Overlap between chunks
)
nodes = parser.get_nodes_from_documents(documents)
```

### 3. Embeddings
Embeddings convert text into numerical vectors that capture semantic meaning. Similar texts have similar vectors.

```python
from llama_index.embeddings.openai import OpenAIEmbedding

embed_model = OpenAIEmbedding(model="text-embedding-ada-002")
vector = embed_model.get_text_embedding("Your text here")
```

### 4. Indexes
Indexes organize nodes for efficient retrieval. Different index types serve different purposes:

- **Vector Index**: Uses embeddings for semantic search
- **Summary Index**: Uses LLM to process all documents
- **Tree Index**: Builds hierarchical summary
- **Keyword Index**: Uses keyword matching

### 5. Query Engines
Query engines combine retrieval with generation to answer questions.

```python
query_engine = index.as_query_engine()
response = query_engine.query("Your question here")
```

## The Complete Pipeline

```
Documents
    ↓
Parsing (Node Creation)
    ↓
Indexing (Create Vector Index)
    ↓
Querying (Retrieve + Generate)
    ↓
Responses (with sources)
```

## Hands-On Example

```python
import os
from dotenv import load_dotenv
from llama_index.core import (
    SimpleDirectoryReader, 
    VectorStoreIndex,
    Settings
)
from llama_index.llms.openai import OpenAI
from llama_index.embeddings.openai import OpenAIEmbedding

# Setup
load_dotenv()
Settings.llm = OpenAI(model="gpt-3.5-turbo")
Settings.embed_model = OpenAIEmbedding(model="text-embedding-ada-002")

# Load documents
documents = SimpleDirectoryReader("./data").load_data()

# Create index
index = VectorStoreIndex.from_documents(documents)

# Query
query_engine = index.as_query_engine()
response = query_engine.query("What is AI?")

print(response)
```

## Key Insights

1. **Embeddings are central**: They enable semantic search
2. **Chunk size matters**: Affects retrieval quality and cost
3. **Index type matters**: Different types for different use cases
4. **Context is everything**: What you retrieve shapes what LLM generates

## Next Steps

- Run the example scripts in order
- Experiment with different parameters
- Build your own document collection
- Try different index types

## Common Pitfalls

❌ Too large chunks → Loses precision in retrieval
❌ Too small chunks → Loses context
❌ No metadata → Hard to understand sources
❌ Poor documents → Garbage in, garbage out
✅ Test and iterate → Find what works for your use case

## Resources

- [LlamaIndex Docs](https://docs.llamaindex.ai)
- [OpenAI API Docs](https://platform.openai.com/docs)
- [Embeddings Guide](https://platform.openai.com/docs/guides/embeddings)

---

Ready to dive in? Start with `01_setup_basics.py`!
