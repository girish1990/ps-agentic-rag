# LlamaIndex Learning Project

A comprehensive project to learn LlamaIndex in detail, covering **data ingestion**, **retrieval**, and **querying with LLM**.

## 📚 Project Structure

```
llamaindex-learning/
├── data/                  # Sample documents for ingestion
├── examples/              # Practical code examples
├── notebooks/             # Interactive Jupyter notebooks
├── tutorials/             # Step-by-step tutorials
├── README.md             # This file
├── requirements.txt      # Python dependencies
└── .env.example         # Environment setup template
```

## 🎯 Learning Objectives

1. **Data Ingestion**
   - Load documents from various sources (PDF, CSV, TXT, Web)
   - Parse and structure unstructured data
   - Handle different document types

2. **Retrieval & Indexing**
   - Understand Vector Stores and Embeddings
   - Create different index types (Vector, Summary, Tree)
   - Implement hybrid search strategies

3. **Querying & LLM Integration**
   - Query indexes with natural language
   - Integrate with OpenAI models
   - Implement RAG (Retrieval Augmented Generation) patterns
   - Chain multiple queries for complex tasks

## ⚙️ Setup Instructions

### 1. Clone/Navigate to Project
```bash
cd llamaindex-learning
```

### 2. Create Virtual Environment
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

### 3. Install Dependencies
```bash
pip install -r requirements.txt
```

### 4. Configure OpenAI API
```bash
cp .env.example .env
# Edit .env and add your OpenAI API key
nano .env
```

Get your API key from: https://platform.openai.com/api-keys

## 📖 Learning Path

### Phase 1: Foundations
- [01_setup_basics.py](examples/01_setup_basics.py) - Basic setup and initialization
- [Foundations Tutorial](tutorials/01_foundations.md) - Detailed concepts

### Phase 2: Data Ingestion
- [02_document_loading.py](examples/02_document_loading.py) - Load documents from various sources
- [03_document_parsing.py](examples/03_document_parsing.py) - Parse and structure documents
- [Data Ingestion Tutorial](tutorials/02_data_ingestion.md) - In-depth guide

### Phase 3: Indexing
- [04_vector_index.py](examples/04_vector_index.py) - Vector-based indexing
- [05_summary_index.py](examples/05_summary_index.py) - Summary index creation
- [06_tree_index.py](examples/06_tree_index.py) - Hierarchical indexing
- [Indexing Tutorial](tutorials/03_indexing.md) - Index strategies

### Phase 4: Querying
- [07_simple_query.py](examples/07_simple_query.py) - Basic querying
- [08_advanced_queries.py](examples/08_advanced_queries.py) - Advanced query techniques
- [09_rag_patterns.py](examples/09_rag_patterns.py) - RAG implementation patterns
- [Querying Tutorial](tutorials/04_querying.md) - Query optimization

### Phase 5: Advanced Topics
- [10_multi_index_fusion.py](examples/10_multi_index_fusion.py) - Combining multiple indexes
- [11_agents.py](examples/11_agents.py) - Building intelligent agents
- [Advanced Patterns Tutorial](tutorials/05_advanced_patterns.md) - Complex scenarios

## 🚀 Quick Start

### Run a Basic Example
```bash
python examples/01_setup_basics.py
```

### Start Learning with Notebooks
```bash
jupyter notebook notebooks/
```

## 📝 Example Usage

### Simple Document Ingestion & Query
```python
from llamaindex import SimpleDirectoryReader, VectorStoreIndex, Settings
from openai import OpenAI

# 1. Load documents
documents = SimpleDirectoryReader("data").load_data()

# 2. Create index
index = VectorStoreIndex.from_documents(documents)

# 3. Create query engine
query_engine = index.as_query_engine()

# 4. Query
response = query_engine.query("What is the main topic?")
print(response)
```

## 🔑 Key Concepts

### Documents
Raw text/data from various sources (PDFs, web pages, databases, etc.)

### Nodes
Chunks of documents that can be indexed individually

### Embeddings
Vector representations of text for semantic search

### Indexes
Data structures for efficient retrieval (Vector, Summary, Tree, Keyword, etc.)

### Query Engines
Interface to retrieve and generate responses from indexes

### Retrievers
Extract relevant data from indexes

### LLM Integration
Use OpenAI models to generate contextual responses

## 🛠️ Common Tasks

### Load Documents from Different Sources
```bash
python examples/02_document_loading.py
```

### Create and Query a Vector Index
```bash
python examples/04_vector_index.py
```

### Build a RAG System
```bash
python examples/09_rag_patterns.py
```

### Run Interactive Queries
```bash
python examples/interactive_chat.py
```

## 📚 Resources

- [LlamaIndex Official Docs](https://docs.llamaindex.ai/)
- [OpenAI API Docs](https://platform.openai.com/docs)
- [Vector Embeddings Guide](https://platform.openai.com/docs/guides/embeddings)
- [RAG Patterns](https://docs.llamaindex.ai/en/stable/use_cases/rag/)

## 🔍 Troubleshooting

### Issue: "OpenAI API key not found"
- Check that `.env` file exists with correct `OPENAI_API_KEY`
- Ensure the key is valid and has proper permissions

### Issue: "Module not found"
```bash
pip install -r requirements.txt
```

### Issue: "Rate limit exceeded"
- Wait a few seconds before retrying
- Consider using batch processing for large datasets

## 📊 Project Progression

| Phase | Topic | Files | Status |
|-------|-------|-------|--------|
| 1 | Foundations | 01_setup_basics.py | ✅ |
| 2 | Data Ingestion | 02_*, 03_* | ✅ |
| 3 | Indexing | 04_*, 05_*, 06_* | ✅ |
| 4 | Querying | 07_*, 08_*, 09_* | ✅ |
| 5 | Advanced | 10_*, 11_* | ✅ |

## 💡 Tips for Learning

1. **Start small**: Begin with simple documents and queries
2. **Understand embeddings**: Vector representations are key to retrieval
3. **Experiment with indexes**: Different indexes suit different use cases
4. **Monitor costs**: Keep track of OpenAI API usage
5. **Read documentation**: Official docs have excellent examples

## 🤝 Contributing

Feel free to add more examples, tutorials, or improvements!

## 📄 License

MIT License - Use for learning purposes.

---

**Happy Learning! 🚀**
