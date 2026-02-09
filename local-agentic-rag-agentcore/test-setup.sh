#!/bin/bash

# Agentic RAG - Test Suite
# Runs comprehensive tests on the agent core setup

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_test() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}TEST: $1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

print_pass() {
    echo -e "${GREEN}✓ PASS: $1${NC}"
}

print_fail() {
    echo -e "${RED}✗ FAIL: $1${NC}"
    exit 1
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

PASS_COUNT=0
FAIL_COUNT=0

# Test 1: Database Connection
print_test "Database Connection"
if python3 << 'EOF'
import psycopg2
try:
    conn = psycopg2.connect(
        host='localhost',
        port=5433,
        database='vectors_db',
        user='admin',
        password='password123'
    )
    cur = conn.cursor()
    cur.execute("SELECT version();")
    version = cur.fetchone()
    print(f"Connected to: {version[0]}")
    cur.close()
    conn.close()
except Exception as e:
    print(f"Error: {e}")
    exit(1)
EOF
then
    print_pass "Database connection working"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Database connection failed"
fi

# Test 2: Pgvector Extension
print_test "Pgvector Extension"
if python3 << 'EOF'
import psycopg2
try:
    conn = psycopg2.connect(
        host='localhost',
        port=5433,
        database='vectors_db',
        user='admin',
        password='password123'
    )
    cur = conn.cursor()
    cur.execute("CREATE EXTENSION IF NOT EXISTS vector;")
    cur.execute("SELECT extname FROM pg_extension WHERE extname = 'vector';")
    if cur.fetchone():
        print("pgvector extension available")
    else:
        raise Exception("pgvector not found")
    cur.close()
    conn.close()
except Exception as e:
    print(f"Error: {e}")
    exit(1)
EOF
then
    print_pass "Pgvector extension available"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Pgvector extension check failed"
fi

# Test 3: Knowledge Base Table
print_test "Knowledge Base Schema"
if python3 << 'EOF'
import psycopg2
try:
    conn = psycopg2.connect(
        host='localhost',
        port=5433,
        database='vectors_db',
        user='admin',
        password='password123'
    )
    cur = conn.cursor()
    cur.execute("""
        SELECT EXISTS (
            SELECT FROM information_schema.tables 
            WHERE table_name = 'knowledge_base'
        );
    """)
    if cur.fetchone()[0]:
        cur.execute("SELECT COUNT(*) FROM knowledge_base;")
        count = cur.fetchone()[0]
        print(f"Knowledge base table exists with {count} rows")
    else:
        raise Exception("knowledge_base table not found")
    cur.close()
    conn.close()
except Exception as e:
    print(f"Error: {e}")
    exit(1)
EOF
then
    print_pass "Knowledge base schema verified"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Knowledge base schema check failed"
fi

# Test 4: Python Imports
print_test "Python Package Imports"
if python3 -c "import strands; import openai; import psycopg2; import pypdf; print('All packages imported successfully')" 2>/dev/null; then
    print_pass "All required packages importable"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Package import failed"
fi

# Test 5: OpenAI API Key
print_test "OpenAI API Configuration"
if grep -q "OPENAI_API_KEY" "$SCRIPT_DIR/.env" && [ $(grep "OPENAI_API_KEY" "$SCRIPT_DIR/.env" | cut -d'=' -f2 | wc -c) -gt 20 ]; then
    KEY_LEN=$(grep "OPENAI_API_KEY" "$SCRIPT_DIR/.env" | cut -d'=' -f2 | wc -c)
    print_pass "OpenAI API key configured ($KEY_LEN chars)"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "OpenAI API key not configured properly"
fi

# Test 6: Agent Script Validation
print_test "Agent Script Syntax"
if python3 -m py_compile "$SCRIPT_DIR/agent.py" 2>/dev/null; then
    print_pass "Agent script syntax valid"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Agent script syntax error"
fi

# Test 7: Ingest Script Validation
print_test "Ingest Script Syntax"
if python3 -m py_compile "$SCRIPT_DIR/ingest.py" 2>/dev/null; then
    print_pass "Ingest script syntax valid"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "Ingest script syntax error"
fi

# Test 8: AWS Configuration
print_test "AWS Configuration"
if aws sts get-caller-identity > /dev/null 2>&1; then
    ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
    print_pass "AWS credentials configured (Account: $ACCOUNT)"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    print_fail "AWS credentials not configured"
fi

# Summary
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}TEST SUMMARY${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Passed: $PASS_COUNT${NC}"
if [ $FAIL_COUNT -gt 0 ]; then
    echo -e "${RED}Failed: $FAIL_COUNT${NC}"
    exit 1
else
    echo -e "${GREEN}All tests passed! ✓${NC}"
fi
