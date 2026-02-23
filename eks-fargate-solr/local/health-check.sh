#!/bin/bash
# Health check script for Solr
set -e

SOLR_URL="http://localhost:8983/solr/admin/ping"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$SOLR_URL")

if [ "$RESPONSE" = "200" ]; then
    exit 0
else
    echo "Solr health check failed with status: $RESPONSE"
    exit 1
fi
