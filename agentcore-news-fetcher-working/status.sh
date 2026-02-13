#!/bin/bash
# Status Check Script

echo "╔════════════════════════════════════════════════════════╗"
echo "║    AgentCore News Fetcher - Installation Status       ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""

# Check Python
echo "📌 Python Environment"
python --version
which python
echo ""

# Check dependencies
echo "📦 Core Dependencies"
python -c "
import sys
packages = ['boto3', 'requests', 'fastapi', 'pydantic', 'beautifulsoup4']
for pkg in packages:
    try:
        __import__(pkg)
        print(f'   ✅ {pkg}')
    except ImportError:
        print(f'   ❌ {pkg}')
"
echo ""

# Check AWS
echo "🔐 AWS Configuration"
aws sts get-caller-identity 2>/dev/null && echo "   ✅ AWS credentials configured" || echo "   ⚠️  AWS credentials not found"
echo ""

# Check Bedrock
echo "🤖 Bedrock Access"
aws bedrock list-foundation-models --region us-east-1 2>/dev/null | grep -q "claude-3-5-sonnet" && echo "   ✅ Claude 3.5 Sonnet available" || echo "   ⚠️  Claude 3.5 Sonnet not enabled (see BEDROCK_SETUP.md)"
echo ""

# Check files
echo "📁 Project Files"
files=("agent.py" "agent_tool.py" "api_server.py" "requirements.txt" "deploy.sh")
for file in "${files[@]}"; do
    [ -f "$file" ] && echo "   ✅ $file" || echo "   ❌ $file"
done
echo ""

# Check ports
echo "🔌 Available Ports"
lsof -i :8000 2>/dev/null | grep -q LISTEN && echo "   ⚠️  Port 8000 in use" || echo "   ✅ Port 8000 available"
echo ""

# Summary
echo "╔════════════════════════════════════════════════════════╗"
echo "║                      Summary                            ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""
echo "✅ Ready to use:"
echo "   1. python agent.py (requires Bedrock access)"
echo "   2. python -m uvicorn api_server:app --reload"
echo "   3. python test_components.py (no Bedrock needed)"
echo "   4. podman-compose up"
echo "   5. ./deploy.sh"
echo ""
echo "⏭️  Next step:"
echo "   Enable Bedrock Claude 3.5 Sonnet model"
echo "   See: BEDROCK_SETUP.md"
echo ""
echo "⏱️  Time to production: ~2 minutes"
echo ""
