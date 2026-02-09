# Quick Start Guide

Get up and running with LlamaIndex in 5 minutes!

## Step 1: Installation (2 minutes)

```bash
# Navigate to project
cd llamaindex-learning

# Create virtual environment
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt
```

## Step 2: Configure OpenAI (1 minute)

```bash
# Copy template
cp .env.example .env

# Edit .env and add your OpenAI API key
nano .env
```

Get your API key from: https://platform.openai.com/api-keys

## Step 3: Run Basic Example (2 minutes)

```bash
python examples/01_setup_basics.py
```

You should see:
```
✅ OpenAI API Key loaded successfully
✅ LlamaIndex modules imported successfully
✅ LLM and Embedding model configured
✅ LLM Response: The capital of France is Paris.
```

## Step 4: Load Your First Documents

```bash
python examples/02_document_loading.py
```

Output:
```
✅ Loaded 3 documents from ./data
   Document 1: sample_document_1.txt
              Content length: 2341 characters
```

## Step 5: Create Your First Index

```bash
python examples/04_vector_index.py
```

This will:
1. Load documents
2. Create embeddings
3. Build a searchable index
4. Answer sample queries

## First RAG Application

Here's a minimal working example:

```python
import os
from dotenv import load_dotenv
from llama_index.core import SimpleDirectoryReader, VectorStoreIndex, Settings
from llama_index.llms.openai import OpenAI
from llama_index.embeddings.openai import OpenAIEmbedding

# 1. Setup
load_dotenv()
api_key = os.getenv("OPENAI_API_KEY")

Settings.llm = OpenAI(model="gpt-3.5-turbo", api_key=api_key)
Settings.embed_model = OpenAIEmbedding(model="text-embedding-ada-002", api_key=api_key)

# 2. Load Documents
documents = SimpleDirectoryReader("./data").load_data()

# 3. Create Index
index = VectorStoreIndex.from_documents(documents)

# 4. Query
query_engine = index.as_query_engine()
response = query_engine.query("What is the main topic?")

# 5. Print Result
print(f"Response: {response}")
print(f"Sources: {[n.metadata['file_name'] for n in response.source_nodes]}")
```

Save as `my_first_rag.py` and run:
```bash
python my_first_rag.py
```

## Common Commands

### Run all examples in order
```bash
python examples/01_setup_basics.py
python examples/02_document_loading.py
python examples/03_document_parsing.py
python examples/04_vector_index.py
python examples/05_summary_index.py
python examples/06_advanced_querying.py
python examples/07_rag_patterns.py
```

### Interactive Learning with Jupyter
```bash
jupyter notebook notebooks/
```

### Check API Usage
```bash
# View .env to see configured API key
cat .env
```

## Troubleshooting

### Issue: "OPENAI_API_KEY not found"
```bash
# Check that .env exists and has your key
cat .env

# Should show:
# OPENAI_API_KEY=sk-...
```

### Issue: "Module not found"
```bash
# Reinstall requirements
pip install -r requirements.txt --upgrade
```

### Issue: "Rate limit exceeded"
- Wait a few seconds
- Check your OpenAI account for current usage
- Consider using gpt-3.5-turbo instead of gpt-4 (faster, cheaper)

## Learning Path

### Beginner (Today)
- [ ] 01_setup_basics.py
- [ ] 02_document_loading.py
- [ ] 04_vector_index.py

### Intermediate (Tomorrow)
- [ ] 03_document_parsing.py
- [ ] 05_summary_index.py
- [ ] 06_advanced_querying.py

### Advanced (Next)
- [ ] 07_rag_patterns.py
- [ ] Build your own application
- [ ] Experiment with parameters

## Key Takeaways

✅ **Documents**: Your raw data
✅ **Parsing**: Split into chunks (nodes)
✅ **Indexing**: Create searchable index (vector embeddings)
✅ **Querying**: Ask questions and get answers
✅ **RAG**: Combine retrieval + generation

## Next Steps

1. **Read tutorials**: Check `tutorials/` folder
2. **Try notebooks**: Run examples in `notebooks/`
3. **Modify examples**: Change parameters and see results
4. **Build something**: Create your own RAG application
5. **Share**: Document your learnings

## Resources

- 📚 [Official LlamaIndex Docs](https://docs.llamaindex.ai/)
- 🔑 [OpenAI API Docs](https://platform.openai.com/docs)
- 📺 [Video Tutorials](https://www.llamaindex.ai/learn)
- 💬 [Community Slack](https://discord.gg/dGcwcsnxhU)

## Tips for Success

1. **Start simple**: Master basics before advanced topics
2. **Experiment**: Try different parameters
3. **Monitor costs**: Keep track of API usage
4. **Read docs**: Official docs are comprehensive
5. **Ask questions**: Community is very helpful

---

**You're ready! Start with `python examples/01_setup_basics.py`** 🚀
