#!/usr/bin/env python
"""
Setup verification script
Tests all components are working correctly
"""

import sys
import json
import os
from datetime import datetime

def test_imports():
    """Test all required imports"""
    print("\n📦 Testing imports...")
    try:
        import boto3
        print("  ✅ boto3")
    except ImportError as e:
        print(f"  ❌ boto3: {e}")
        return False
    
    try:
        import requests
        print("  ✅ requests")
    except ImportError as e:
        print(f"  ❌ requests: {e}")
        return False
    
    try:
        import feedparser
        print("  ✅ feedparser")
    except ImportError as e:
        print(f"  ❌ feedparser: {e}")
        return False
    
    try:
        import bs4
        print("  ✅ beautifulsoup4")
    except ImportError as e:
        print(f"  ❌ beautifulsoup4: {e}")
        return False
    
    try:
        import fastapi
        print("  ✅ fastapi")
    except ImportError as e:
        print(f"  ❌ fastapi: {e}")
        return False
    
    try:
        from agent_tool import TOOLS, process_tool_call
        print("  ✅ agent_tool")
    except ImportError as e:
        print(f"  ❌ agent_tool: {e}")
        return False
    
    try:
        from agent import NewsAgent
        print("  ✅ agent")
    except ImportError as e:
        print(f"  ❌ agent: {e}")
        return False
    
    return True


def test_aws_credentials():
    """Test AWS credentials"""
    print("\n🔐 Testing AWS credentials...")
    try:
        import boto3
        sts = boto3.client('sts', region_name='us-east-1')
        identity = sts.get_caller_identity()
        print(f"  ✅ AWS Account: {identity['Account']}")
        print(f"  ✅ User ARN: {identity['Arn']}")
        return True
    except Exception as e:
        print(f"  ❌ AWS Credentials: {e}")
        print("     Solution: Configure AWS credentials in ~/.aws/credentials")
        return False


def test_bedrock_access():
    """Test Bedrock access"""
    print("\n🤖 Testing Bedrock access...")
    try:
        import boto3
        bedrock = boto3.client('bedrock', region_name='us-east-1')
        models = bedrock.list_foundation_models()
        
        found_claude = False
        for model in models.get('modelSummaries', []):
            if 'claude' in model.get('modelId', '').lower():
                found_claude = True
                print(f"  ✅ Found model: {model['modelId']}")
            
        if not found_claude:
            print("  ⚠️  No Claude models found in available models")
            print("     Solution: Enable model access in Bedrock console")
        
        return True
    except Exception as e:
        print(f"  ❌ Bedrock access: {e}")
        print("     Solution: Enable Bedrock in your AWS region")
        return False


def test_tools():
    """Test news fetching tools"""
    print("\n🛠️  Testing news tools...")
    from agent_tool import fetch_google_news, fetch_hackernews_top
    
    try:
        print("  Testing Google News...")
        result = fetch_google_news("AI", max_items=2)
        if result['status'] == 'success':
            print(f"    ✅ Google News: {result['count']} articles")
        else:
            print(f"    ⚠️  Google News: {result.get('error', 'Unknown error')}")
    except Exception as e:
        print(f"    ❌ Google News: {e}")
    
    try:
        print("  Testing Hacker News...")
        result = fetch_hackernews_top(max_items=2)
        if result['status'] == 'success':
            print(f"    ✅ Hacker News: {result['count']} stories")
        else:
            print(f"    ⚠️  Hacker News: {result.get('error', 'Unknown error')}")
    except Exception as e:
        print(f"    ❌ Hacker News: {e}")
    
    return True


def test_environment():
    """Test environment configuration"""
    print("\n🌍 Testing environment...")
    
    regions = {
        'AWS_REGION': os.getenv('AWS_REGION', 'us-east-1'),
        'MODEL_ID': os.getenv('MODEL_ID', 'anthropic.claude-3-5-sonnet-20241022'),
        'LOG_LEVEL': os.getenv('LOG_LEVEL', 'INFO'),
        'PORT': os.getenv('PORT', '8000'),
    }
    
    for key, value in regions.items():
        print(f"  {key}: {value}")
    
    return True


def test_docker():
    """Test Docker/Podman availability"""
    print("\n🐳 Testing Docker/Podman...")
    import subprocess
    
    for cmd in ['docker', 'podman']:
        try:
            result = subprocess.run([cmd, '--version'], capture_output=True, text=True)
            print(f"  ✅ {cmd}: {result.stdout.strip()}")
        except FileNotFoundError:
            print(f"  ❌ {cmd}: Not installed")
    
    return True


def run_all_tests():
    """Run all verification tests"""
    print("=" * 60)
    print("🔍 AgentCore News Fetcher - Setup Verification")
    print(f"Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("=" * 60)
    
    results = {
        "Imports": test_imports(),
        "AWS Credentials": test_aws_credentials(),
        "Bedrock Access": test_bedrock_access(),
        "News Tools": test_tools(),
        "Environment": test_environment(),
        "Docker/Podman": test_docker(),
    }
    
    print("\n" + "=" * 60)
    print("📊 Summary")
    print("=" * 60)
    
    passed = sum(1 for v in results.values() if v)
    total = len(results)
    
    for test, result in results.items():
        status = "✅ PASS" if result else "❌ FAIL"
        print(f"{status}: {test}")
    
    print(f"\nTotal: {passed}/{total} tests passed")
    
    if passed == total:
        print("\n🎉 All systems ready! You can now:")
        print("   1. Run: python agent.py 'Get me the latest news'")
        print("   2. Or:  python -m uvicorn api_server:app --reload")
        print("   3. Or:  podman-compose up")
    else:
        print("\n⚠️  Some components need attention. See errors above.")
    
    print("=" * 60)
    
    return passed == total


if __name__ == "__main__":
    success = run_all_tests()
    sys.exit(0 if success else 1)
