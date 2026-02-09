"""
01_setup_basics.py

Basic setup and initialization for LlamaIndex with OpenAI.
This is the starting point - understand how to configure LlamaIndex and OpenAI integration.

Key Concepts:
- Environment setup
- OpenAI integration
- Basic LlamaIndex configuration
- Logging and debugging
"""

import os
from dotenv import load_dotenv
import logging

# ============================================================================
# STEP 1: Load environment variables
# ============================================================================
load_dotenv()

# Get your API key from .env file
openai_api_key = os.getenv("OPENAI_API_KEY")
if not openai_api_key:
    raise ValueError(
        "❌ OPENAI_API_KEY not found in .env file. "
        "Please copy .env.example to .env and add your API key."
    )

print("✅ OpenAI API Key loaded successfully")

# ============================================================================
# STEP 2: Set up logging (helpful for debugging)
# ============================================================================
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)
logger.info("Logging configured")

# ============================================================================
# STEP 3: Import and configure LlamaIndex
# ============================================================================
try:
    from llama_index.core import Settings
    from llama_index.llms.openai import OpenAI
    from llama_index.embeddings.openai import OpenAIEmbedding
    
    print("✅ LlamaIndex modules imported successfully")
except ImportError as e:
    print(f"❌ Error importing LlamaIndex: {e}")
    print("Install with: pip install -r requirements.txt")
    exit(1)

# ============================================================================
# STEP 4: Configure LLM and Embedding Model
# ============================================================================
# Initialize the LLM (Large Language Model)
llm = OpenAI(
    model="gpt-3.5-turbo",
    api_key=openai_api_key,
    temperature=0.7  # 0=deterministic, 1=creative
)

# Initialize the Embedding Model (converts text to vectors)
embed_model = OpenAIEmbedding(
    model="text-embedding-ada-002",
    api_key=openai_api_key
)

# Set these as defaults for LlamaIndex
Settings.llm = llm
Settings.embed_model = embed_model
Settings.chunk_size = 512  # Size of text chunks for indexing
Settings.chunk_overlap = 20  # Overlap between chunks

print("✅ LLM and Embedding model configured")
print(f"   LLM: {llm.model}")
print(f"   Embedding Model: {embed_model.model}")
print(f"   Chunk Size: {Settings.chunk_size}")

# ============================================================================
# STEP 5: Test the setup
# ============================================================================
print("\n" + "="*60)
print("Testing LLM connectivity...")
print("="*60)

try:
    # Simple test to verify LLM is working
    response = llm.complete("What is the capital of France?")
    print(f"✅ LLM Response: {response}")
except Exception as e:
    print(f"❌ Error testing LLM: {e}")
    exit(1)

# ============================================================================
# STEP 6: Print configuration summary
# ============================================================================
print("\n" + "="*60)
print("CONFIGURATION SUMMARY")
print("="*60)
print(f"""
✅ Setup Complete!

Configuration Details:
  - OpenAI API Key: Loaded ✓
  - LLM Model: {llm.model}
  - Embedding Model: {embed_model.model}
  - Chunk Size: {Settings.chunk_size}
  - Temperature: {llm.temperature}

Next Steps:
  1. Run: python examples/02_document_loading.py
  2. Learn about data ingestion
  3. Progress through the learning path in README.md
  
Tips:
  - Keep your API key secure (never commit .env)
  - Monitor your OpenAI usage and costs
  - Experiment with different temperatures and models
  - Check the logs for debugging information
""")

# ============================================================================
# BONUS: Function to verify setup at runtime
# ============================================================================
def verify_setup():
    """
    Utility function to verify the setup is working correctly.
    Call this function in other scripts to ensure everything is configured.
    """
    try:
        assert Settings.llm is not None, "LLM not configured"
        assert Settings.embed_model is not None, "Embed model not configured"
        return True
    except AssertionError as e:
        logger.error(f"Setup verification failed: {e}")
        return False


if __name__ == "__main__":
    # Verify setup
    if verify_setup():
        print("\n✅ All systems ready! You can now use LlamaIndex.")
    else:
        print("\n❌ Setup verification failed. Check configuration.")
