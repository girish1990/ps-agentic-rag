#!/bin/bash
# Fast installation script for AgentCore News Fetcher
# Optimized for M1 Mac

set -e

echo "🚀 Installing AgentCore News Fetcher"
echo "======================================"

# Check Python version
PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}' | cut -d. -f1,2)
echo "📌 Python Version: $PYTHON_VERSION"

if [[ "$PYTHON_VERSION" != "3.11" && "$PYTHON_VERSION" != "3.12" && "$PYTHON_VERSION" != "3.13" ]]; then
    echo "⚠️  Warning: Python 3.11+ recommended (found $PYTHON_VERSION)"
fi

# Step 1: Upgrade pip and install build tools
echo ""
echo "📦 Step 1: Upgrading pip and installing build tools..."
python3 -m pip install --upgrade pip setuptools wheel --quiet

# Step 2: Install dependencies with pre-built wheels (avoid building from source)
echo "📦 Step 2: Installing dependencies (using pre-built wheels)..."
python3 -m pip install \
    --only-binary :all: \
    --prefer-binary \
    -r requirements.txt \
    --quiet

echo ""
echo "✅ Installation complete!"
echo ""
echo "📛 Installed packages:"
pip list | grep -E "(boto3|requests|fastapi|pydantic|feedparser|beautifulsoup)"

echo ""
echo "🧪 Verifying installation..."
python3 -c "from agent import NewsAgent; print('✅ Agent imports successfully')"
python3 -c "from agent_tool import TOOLS; print('✅ Tools imported successfully')"
python3 -c "from api_server import app; print('✅ API server imports successfully')"

echo ""
echo "🎉 All set! You can now run:"
echo "   python agent.py 'Get me the latest news'"
echo "   python -m uvicorn api_server:app --reload"
echo "   podman-compose up (for M1 Mac)"
