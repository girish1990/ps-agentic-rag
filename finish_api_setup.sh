#!/bin/bash
set -e

# Set variables
API_ID="qaxe8i8hmh"
REGION="us-east-1"
LAMBDA_NAME="news-fetcher-agent"

# Get values
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
FUNCTION_ARN=$(aws lambda get-function --function-name "$LAMBDA_NAME" --region "$REGION" --query 'Configuration.FunctionArn' --output text)
NEWS_RESOURCE_ID=$(aws apigateway get-resources --rest-api-id "$API_ID" --region "$REGION" --query "items[?path=='/news'].id" --output text)

echo "=== Configuration ==="
echo "API_ID: $API_ID"
echo "REGION: $REGION"
echo "ACCOUNT_ID: $ACCOUNT_ID"
echo "LAMBDA_NAME: $LAMBDA_NAME"
echo "FUNCTION_ARN: $FUNCTION_ARN"
echo "NEWS_RESOURCE_ID: $NEWS_RESOURCE_ID"
echo ""

if [[ -z "$FUNCTION_ARN" ]] || [[ -z "$NEWS_RESOURCE_ID" ]]; then
  echo "ERROR: Missing FUNCTION_ARN or NEWS_RESOURCE_ID"
  exit 1
fi

echo "=== Setting up POST method and integration ==="

# Ensure POST method exists
echo "Creating POST method..."
aws apigateway put-method \
  --rest-api-id "$API_ID" --resource-id "$NEWS_RESOURCE_ID" \
  --http-method POST --authorization-type NONE --region "$REGION" || echo "POST method already exists"

# Put integration with correct AWS_PROXY URI format
echo "Creating Lambda integration..."
aws apigateway put-integration \
  --rest-api-id "$API_ID" \
  --resource-id "$NEWS_RESOURCE_ID" \
  --http-method POST \
  --type AWS_PROXY \
  --integration-http-method POST \
  --uri "arn:aws:apigateway:${REGION}:lambda:path/2015-03-31/functions/${FUNCTION_ARN}/invocations" \
  --region "$REGION"

echo "✅ Integration created"

# Grant permission
echo "Adding Lambda invoke permission..."
aws lambda add-permission \
  --function-name "$LAMBDA_NAME" \
  --statement-id "apigw-${API_ID}-POST-news" \
  --action "lambda:InvokeFunction" \
  --principal "apigateway.amazonaws.com" \
  --source-arn "arn:aws:execute-api:${REGION}:${ACCOUNT_ID}:${API_ID}/*/POST/news" \
  --region "$REGION" 2>/dev/null || echo "Permission already exists"

echo "✅ Lambda permission added"

# Deploy
echo "Deploying API to prod stage..."
aws apigateway create-deployment \
  --rest-api-id "$API_ID" \
  --stage-name prod \
  --description "Updated $(date)" \
  --region "$REGION" > /dev/null

echo "✅ API deployed"
echo ""
echo "=== Testing ==="
curl -s -X POST "https://${API_ID}.execute-api.${REGION}.amazonaws.com/prod/news" \
  -H "Content-Type: application/json" \
  -d '{"message":"Get me the latest news","max_iterations":2}' | python3 -m json.tool 2>/dev/null | head -30 || echo "API endpoint responding..."
