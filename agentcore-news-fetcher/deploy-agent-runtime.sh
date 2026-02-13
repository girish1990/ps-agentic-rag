#!/bin/bash
#
# Deploy News Agent using AWS Bedrock Agent Runtime
# Simpler alternative to Lambda - uses managed Bedrock Agents
#
# Usage: ./deploy-agent-runtime.sh
#

set -e

REGION="${AWS_REGION:-us-east-1}"
AGENT_NAME="news-fetcher-bedrock-agent"
LAMBDA_FUNCTION_NAME="${AGENT_NAME}-runtime"

echo "============================================================"
echo "Deploying with Bedrock Agent Runtime"
echo "============================================================"
echo ""

# Step 1: Create Lambda wrapper for AgentRuntime
echo "Step 1: Creating Lambda wrapper for bedrock-agent-runtime..."

mkdir -p lambda_agent_runtime

cat > lambda_agent_runtime/agent_runtime_handler.py << 'EOF'
"""
Lambda handler that wraps Bedrock Agent Runtime calls.
Provides HTTP interface to invoke Bedrock agents.
"""

import json
import boto3
import uuid
from typing import Any, Dict

bedrock_agent = boto3.client("bedrock-agent-runtime", region_name="us-east-1")

def lambda_handler(event: Dict[str, Any], context: Any) -> Dict:
    """
    Lambda handler for Bedrock Agent Runtime
    
    Expected event:
    {
        "message": "What is the latest news?",
        "agentId": "...",
        "agentAliasId": "..."
    }
    """
    try:
        # Parse request
        body = event.get("body", "{}")
        if isinstance(body, str):
            request = json.loads(body)
        else:
            request = body
        
        message = request.get("message", "Get me the latest news")
        agent_id = request.get("agentId") or event.get("agentId")
        agent_alias_id = request.get("agentAliasId") or event.get("agentAliasId")
        session_id = request.get("sessionId", f"session-{uuid.uuid4()}")
        
        if not agent_id or not agent_alias_id:
            return {
                "statusCode": 400,
                "body": json.dumps({
                    "error": "Missing agentId or agentAliasId",
                    "message": "Provide agentId and agentAliasId in request"
                })
            }
        
        print(f"Invoking agent {agent_id} with message: {message[:100]}")
        
        # Invoke agent
        response = bedrock_agent.invoke_agent(
            agentId=agent_id,
            agentAliasId=agent_alias_id,
            sessionId=session_id,
            inputText=message,
        )
        
        # Stream response
        response_text = ""
        for event_item in response.get("completion", []):
            if "text" in event_item:
                response_text += event_item["text"]
        
        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({
                "status": "success",
                "response": response_text,
                "sessionId": session_id,
                "agentId": agent_id
            })
        }
        
    except Exception as e:
        print(f"Error: {str(e)}")
        return {
            "statusCode": 500,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({
                "status": "error",
                "error": str(e)
            })
        }

if __name__ == "__main__":
    # Test locally
    test_event = {
        "message": "What is trending in tech?",
        "agentId": "YOUR_AGENT_ID",
        "agentAliasId": "YOUR_AGENT_ALIAS_ID"
    }
    print(json.dumps(lambda_handler(test_event, None), indent=2))
EOF

# Create dependencies
cat > lambda_agent_runtime/requirements.txt << 'EOF'
boto3>=1.34.0
botocore>=1.34.0
EOF

# Package
cd lambda_agent_runtime
pip install -r requirements.txt -t . --quiet 2>/dev/null || true
zip -r ../lambda_bedrock_agent_runtime.zip . > /dev/null 2>&1
cd ..

echo "  ✅ Lambda wrapper created"

# Step 2: Create IAM role
echo ""
echo "Step 2: Setting up IAM role..."

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ROLE_NAME="lambda-bedrock-agent-runtime-role"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

if aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
    echo "  ✅ Role already exists"
else
    echo "  Creating role..."
    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document '{
            "Version": "2012-10-17",
            "Statement": [{
                "Effect": "Allow",
                "Principal": {"Service": "lambda.amazonaws.com"},
                "Action": "sts:AssumeRole"
            }]
        }' > /dev/null
    
    # Attach basic Lambda policy
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" > /dev/null
    
    # Add Bedrock Agent Runtime permissions
    aws iam put-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-name "bedrock-agent-runtime" \
        --policy-document '{
            "Version": "2012-10-17",
            "Statement": [{
                "Effect": "Allow",
                "Action": [
                    "bedrock-agent-runtime:InvokeAgent",
                    "bedrock-agent:GetAgent",
                    "bedrock-agent:GetAgentAlias"
                ],
                "Resource": "*"
            }]
        }' > /dev/null
    
    sleep 2
    echo "  ✅ Role created"
fi

# Step 3: Create or update Lambda function
echo ""
echo "Step 3: Creating Lambda function..."

if aws lambda get-function --function-name "$LAMBDA_FUNCTION_NAME" --region "$REGION" 2>/dev/null; then
    echo "  Updating existing function..."
    aws lambda update-function-code \
        --function-name "$LAMBDA_FUNCTION_NAME" \
        --zip-file "fileb://lambda_bedrock_agent_runtime.zip" \
        --region "$REGION" > /dev/null
else
    echo "  Creating new function..."
    aws lambda create-function \
        --function-name "$LAMBDA_FUNCTION_NAME" \
        --runtime python3.11 \
        --role "$ROLE_ARN" \
        --handler "agent_runtime_handler.lambda_handler" \
        --zip-file "fileb://lambda_bedrock_agent_runtime.zip" \
        --timeout 60 \
        --memory-size 256 \
        --region "$REGION" > /dev/null
fi

echo "  ✅ Lambda function ready"

# Step 4: Create API Gateway (if not already done)
echo ""
echo "Step 4: Setting up API Gateway..."

# Check if API already exists
API_ID=$(aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='news-agent-runtime-api'].id" --output text)

if [ -z "$API_ID" ]; then
    echo "  Creating new API..."
    API_RESPONSE=$(aws apigateway create-rest-api \
        --name "news-agent-runtime-api" \
        --description "API for Bedrock Agent Runtime news fetcher" \
        --region "$REGION")
    
    API_ID=$(echo "$API_RESPONSE" | grep -o '"id":"[^"]*' | cut -d'"' -f4)
    sleep 1
fi

# Get root resource
ROOT_ID=$(aws apigateway get-resources --rest-api-id "$API_ID" --region "$REGION" --query 'items[?path==/].id' --output text)

# Create /agent resource
AGENT_RESOURCE=$(aws apigateway get-resources --rest-api-id "$API_ID" --region "$REGION" --query "items[?path=='/agent'].id" --output text)
if [ -z "$AGENT_RESOURCE" ]; then
    AGENT_RESOURCE=$(aws apigateway create-resource \
        --rest-api-id "$API_ID" \
        --parent-id "$ROOT_ID" \
        --path-part "agent" \
        --region "$REGION" | grep -o '"id":"[^"]*' | cut -d'"' -f4)
fi

# Create POST method
aws apigateway put-method \
    --rest-api-id "$API_ID" \
    --resource-id "$AGENT_RESOURCE" \
    --http-method POST \
    --authorization-type NONE \
    --region "$REGION" 2>/dev/null || true

# Create integration
LAMBDA_ARN=$(aws lambda get-function --function-name "$LAMBDA_FUNCTION_NAME" --region "$REGION" --query 'Configuration.FunctionArn' --output text)
INTEGRATION_URI="arn:aws:apigateway:${REGION}:lambda:path/2015-03-31/functions/${LAMBDA_ARN}/invocations"

aws apigateway put-integration \
    --rest-api-id "$API_ID" \
    --resource-id "$AGENT_RESOURCE" \
    --http-method POST \
    --type AWS_PROXY \
    --integration-http-method POST \
    --uri "$INTEGRATION_URI" \
    --region "$REGION" > /dev/null

# Grant Lambda permission
aws lambda add-permission \
    --function-name "$LAMBDA_FUNCTION_NAME" \
    --statement-id "apigw-invoke-${API_ID}" \
    --action "lambda:InvokeFunction" \
    --principal "apigateway.amazonaws.com" \
    --region "$REGION" 2>/dev/null || true

# Deploy
DEPLOYMENT=$(aws apigateway create-deployment \
    --rest-api-id "$API_ID" \
    --stage-name prod \
    --description "News agent runtime API" \
    --region "$REGION")

ENDPOINT="https://${API_ID}.execute-api.${REGION}.amazonaws.com/prod/agent"

echo "  ✅ API Gateway configured"
echo ""
echo "============================================================"
echo "✅ Bedrock Agent Runtime Deployment Complete"
echo "============================================================"
echo ""
echo "API Endpoint: $ENDPOINT"
echo ""
echo "Usage:"
echo ""
echo "curl -X POST $ENDPOINT \\"
echo "  -H 'Content-Type: application/json' \\"
echo "  -d '{"
echo "    \"message\": \"What is the latest tech news?\","
echo "    \"agentId\": \"YOUR_AGENT_ID\","
echo "    \"agentAliasId\": \"YOUR_AGENT_ALIAS_ID\""
echo "  }'"
echo ""
echo "Steps to complete setup:"
echo "  1. First run: ./deploy-bedrock-agents.sh (creates the agent)"
echo "  2. Get your Agent ID and Alias ID from the output"
echo "  3. Use them in requests to this endpoint"
echo ""
echo "============================================================"
