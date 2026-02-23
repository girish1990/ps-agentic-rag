#!/bin/bash

# Local Podman Docker Compose deployment
# This script handles deployment using Podman with Docker Compose

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
LOCAL_DIR="$PROJECT_DIR/local"

echo "=========================================="
echo "Solr Local Podman Deployment Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${YELLOW}[*] Checking prerequisites...${NC}"
if ! command -v podman &> /dev/null; then
    echo -e "${RED}[!] Podman is not installed. Please install Podman.${NC}"
    echo "    For macOS with M1: brew install podman"
    exit 1
fi

# Check for podman-compose
if ! command -v podman-compose &> /dev/null; then
    echo -e "${YELLOW}[!] podman-compose is not installed. Installing...${NC}"
    pip install podman-compose
fi

echo -e "${GREEN}[✓] Prerequisites check passed${NC}"
echo ""

# Create data directory
echo -e "${YELLOW}[*] Creating data directory...${NC}"
mkdir -p "$LOCAL_DIR/data/solr"
echo -e "${GREEN}[✓] Data directory created${NC}"
echo ""

# Copy health check script to local directory (for docker-compose context)
echo -e "${YELLOW}[*] Preparing scripts...${NC}"
if [ ! -f "$LOCAL_DIR/health-check.sh" ]; then
    cat > "$LOCAL_DIR/health-check.sh" <<'EOF'
#!/bin/bash
set -e
SOLR_URL="http://localhost:8983/solr/admin/ping"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$SOLR_URL")
if [ "$RESPONSE" = "200" ]; then
    exit 0
else
    echo "Solr health check failed with status: $RESPONSE"
    exit 1
fi
EOF
    chmod +x "$LOCAL_DIR/health-check.sh"
fi
echo -e "${GREEN}[✓] Scripts prepared${NC}"
echo ""

# Stop existing containers
echo -e "${YELLOW}[*] Stopping any existing Solr containers...${NC}"
cd "$LOCAL_DIR"
podman-compose down 2>/dev/null || true
echo -e "${GREEN}[✓] Existing containers stopped${NC}"
echo ""

# Build and start
echo -e "${YELLOW}[*] Building Solr image...${NC}"
podman-compose build --no-cache
echo -e "${GREEN}[✓] Image built${NC}"
echo ""

echo -e "${YELLOW}[*] Starting Solr container...${NC}"
podman-compose up -d
echo -e "${GREEN}[✓] Container started${NC}"
echo ""

# Wait for Solr to be ready
echo -e "${YELLOW}[*] Waiting for Solr to be ready (this may take a minute)...${NC}"
max_attempts=30
attempt=0
while [ $attempt -lt $max_attempts ]; do
    if curl -s http://localhost:8983/solr/ > /dev/null 2>&1; then
        echo -e "${GREEN}[✓] Solr is ready${NC}"
        break
    fi
    attempt=$((attempt + 1))
    echo -e "${YELLOW}[*] Attempt $attempt/$max_attempts...${NC}"
    sleep 2
done

if [ $attempt -eq $max_attempts ]; then
    echo -e "${RED}[!] Solr failed to start. Check logs with: podman-compose logs${NC}"
    exit 1
fi
echo ""

# Display container status
echo -e "${YELLOW}[*] Container status:${NC}"
podman-compose ps
echo ""

# Test Solr connection
echo -e "${YELLOW}[*] Testing Solr connection...${NC}"
SOLR_VERSION=$(curl -s http://localhost:8983/solr/admin/info/system | grep -o '"solrVersion":"[^"]*' | cut -d'"' -f4)
echo -e "${GREEN}[✓] Solr version: $SOLR_VERSION${NC}"
echo ""

echo -e "${GREEN}=========================================="
echo "Solr Deployment Complete!"
echo "==========================================${NC}"
echo ""
echo -e "${GREEN}Access Solr:${NC}"
echo "  Web UI: http://localhost:8983/solr"
echo "  API:    http://localhost:8983/solr/api"
echo ""
echo -e "${GREEN}Data Location:${NC}"
echo "  $LOCAL_DIR/data/solr"
echo ""

echo -e "${YELLOW}Useful Commands:${NC}"
echo "  View logs:        podman-compose logs -f"
echo "  Stop container:   podman-compose stop"
echo "  Start container:  podman-compose start"
echo "  Remove container: podman-compose down"
echo "  Clean data:       rm -rf $LOCAL_DIR/data/solr"
echo ""

echo -e "${YELLOW}Create a test collection:${NC}"
echo "  curl -X GET 'http://localhost:8983/solr/admin/collections?action=CREATE&name=test&numShards=1&replicationFactor=1'"
echo ""

echo -e "${YELLOW}Test data insertion:${NC}"
echo "  curl -X POST -H 'Content-Type: application/json' 'http://localhost:8983/solr/test/update?commit=true' -d '{\"add\": {\"doc\": {\"id\": \"1\", \"title\": \"Test Doc\"}}}'"
echo ""

echo -e "${YELLOW}Query test:${NC}"
echo "  curl -X GET 'http://localhost:8983/solr/test/select?q=*:*'"
echo ""
