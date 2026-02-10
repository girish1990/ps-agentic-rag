#!/bin/bash
# Script to start the Weather Agent API locally

echo "Starting Weather Agent API..."
# Check if .env file exists and source it
if [ -f .env ]; then
  echo "Loading environment variables from .env"
  source .env
else
  echo "WARNING: .env file not found. Ensure AWS credentials are set in your environment."
fi

uvicorn agent:app --host 0.0.0.0 --port 8001 --reload