#!/bin/bash
# Quick AWS Deployment Start Script
# Run this first to get everything ready

set -e

PROJECT_DIR="/Users/girnatas0/learning/WS/genAI/ps-agentic-rag/local-agentic-rag-agentcore"
AWS_DIR="$PROJECT_DIR/aws"

echo "🚀 Agentic RAG - AWS Deployment Quick Start"
echo "==========================================="
echo ""

# Step 1: Verify AWS Setup
echo "✓ Step 1: Checking AWS Configuration..."
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS credentials not configured!"
    echo "Run: aws configure"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region 2>/dev/null || echo "us-east-1")
echo "  AWS Account: $ACCOUNT_ID"
echo "  AWS Region: $REGION"

# Step 2: Check OpenAI API Key
echo ""
echo "✓ Step 2: Checking OpenAI API Key..."
if grep -q "OPENAI_API_KEY" "$PROJECT_DIR/.env" 2>/dev/null; then
    KEY=$(grep OPENAI_API_KEY "$PROJECT_DIR/.env" | cut -d '=' -f2 | head -c 20)
    if [ ! -z "$KEY" ]; then
        echo "  ✓ OpenAI API Key found"
    else
        echo "  ⚠️ OpenAI API Key is empty!"
        echo "  Edit: $PROJECT_DIR/.env"
        exit 1
    fi
else
    echo "  ⚠️ .env file missing OPENAI_API_KEY"
    exit 1
fi

# Step 3: Show deployment options
echo ""
echo "✓ Step 3: Ready for Deployment"
echo ""
echo "Choose deployment method:"
echo ""
echo "A) INTERACTIVE (Recommended for first time)"
echo "   cd $AWS_DIR"
echo "   ./deploy.sh"
echo ""
echo "B) AUTOMATED (Full deployment - no prompts)"
echo "   cd $AWS_DIR"
echo "   ./deploy.sh full"
echo ""
echo "C) STEP-BY-STEP (Manual control)"
echo "   cd $AWS_DIR"
echo "   ./init-agent-core.sh"
echo "   ./deploy.sh check"
echo "   ./deploy.sh infra"
echo "   ./deploy.sh ecr"
echo "   ./deploy.sh image"
echo "   ./deploy.sh secrets"
echo ""
echo "D) VIEW DOCUMENTATION"
echo "   cat AWS_DEPLOYMENT_SETUP_COMPLETE.md"
echo "   cat $AWS_DIR/README.md"
echo ""
echo "Ready? Choose A, B, C, or D above 👆"
