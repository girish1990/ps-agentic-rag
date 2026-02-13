#!/bin/bash
# AWS Deployment Script for News Fetcher Agent
# Deploys to AWS Lambda + API Gateway

set -e

PROJECT_NAME="agentcore-news-fetcher"
AWS_REGION="${AWS_REGION:-us-east-1}"
LAMBDA_ROLE="NewsAgentLambdaExecutionRole"
LAMBDA_FUNCTION_NAME="news-fetcher-agent"
API_GATEWAY_NAME="NewsAgentAPI"

echo "🚀 Deploying News Fetcher Agent to AWS..."
echo "Region: $AWS_REGION"
echo "Project: $PROJECT_NAME"

# Create Lambda execution role if it doesn't exist
echo "📋 Creating Lambda execution role..."
aws iam create-role \
    --role-name "$LAMBDA_ROLE" \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {"Service": "lambda.amazonaws.com"},
            "Action": "sts:AssumeRole"
        }]
    }' \
    --region "$AWS_REGION" 2>/dev/null || echo "Role already exists"

# Attach Bedrock policy
echo "🔑 Attaching Bedrock policy to role..."
aws iam put-role-policy \
    --role-name "$LAMBDA_ROLE" \
    --policy-name "BedrockAccessPolicy" \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Action": [
                "bedrock:InvokeModel",
                "bedrock:InvokeModelWithResponseStream"
            ],
            "Resource": "*"
        }]
    }' \
    --region "$AWS_REGION"

# Attach basic Lambda execution policy
echo "🔑 Attaching Lambda execution policy..."
aws iam attach-role-policy \
    --role-name "$LAMBDA_ROLE" \
    --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole" \
    --region "$AWS_REGION"

# Wait for role to be available
sleep 10

# Create deployment package
echo "📦 Creating deployment package..."
rm -rf lambda_package
mkdir -p lambda_package
cd lambda_package

# Copy files
cp ../agent.py .
cp ../agent_tool.py .
cp ../requirements.txt .

# Install dependencies
pip install -r requirements.txt -t . --quiet

# Create zip file
zip -r ../lambda_function.zip . > /dev/null
cd ..

echo "✅ Deployment package created"

# Get role ARN
ROLE_ARN=$(aws iam get-role --role-name "$LAMBDA_ROLE" --region "$AWS_REGION" --query 'Role.Arn' --output text)

# Create or update Lambda function
echo "🔧 Creating/updating Lambda function..."
if aws lambda get-function --function-name "$LAMBDA_FUNCTION_NAME" --region "$AWS_REGION" 2>/dev/null; then
    # Update existing function
    aws lambda update-function-code \
        --function-name "$LAMBDA_FUNCTION_NAME" \
        --zip-file "fileb://lambda_function.zip" \
        --region "$AWS_REGION" \
        --no-cli-pager
else
    # Create new function
    aws lambda create-function \
        --function-name "$LAMBDA_FUNCTION_NAME" \
        --runtime python3.11 \
        --role "$ROLE_ARN" \
        --handler "agent.lambda_handler" \
        --zip-file "fileb://lambda_function.zip" \
        --timeout 60 \
        --memory-size 512 \
        --environment "{\"Variables\":{\"DEPLOY_AWS_REGION\":\"$AWS_REGION\"}}" \
        --region "$AWS_REGION" \
        --no-cli-pager
fi

echo "✅ Lambda function deployed"

# Create API Gateway
echo "🌐 Setting up API Gateway..."
API_ID=$(aws apigateway create-rest-api \
    --name "$API_GATEWAY_NAME" \
    --description "News Fetcher Agent API" \
    --endpoint-configuration types=REGIONAL \
    --region "$AWS_REGION" \
    --no-cli-pager \
    --query 'id' \
    --output text 2>/dev/null || aws apigateway get-rest-apis \
    --region "$AWS_REGION" \
    --no-cli-pager \
    --query "items[?name=='$API_GATEWAY_NAME'].id" \
    --output text | head -1)

if [ -z "$API_ID" ]; then
    echo "❌ Failed to create/get API Gateway"
    exit 1
fi

echo "✅ API Gateway created: $API_ID"

# Get root resource ID
ROOT_ID=$(aws apigateway get-resources \
    --rest-api-id "$API_ID" \
    --region "$AWS_REGION" \
    --no-cli-pager \
    --query 'items[0].id' \
    --output text)

# Create /news resource
NEWS_RESOURCE_ID=$(aws apigateway create-resource \
    --rest-api-id "$API_ID" \
    --parent-id "$ROOT_ID" \
    --path-part "news" \
    --region "$AWS_REGION" \
    --no-cli-pager \
    --query 'id' \
    --output text 2>/dev/null || aws apigateway get-resources \
    --rest-api-id "$API_ID" \
    --region "$AWS_REGION" \
    --no-cli-pager \
    --query "items[?pathPart=='news'].id" \
    --output text)

echo "✅ API resources created"

echo ""
echo "🎉 Deployment complete!"
echo ""
echo "📊 Lambda Function:"
echo "   Name: $LAMBDA_FUNCTION_NAME"
echo "   Region: $AWS_REGION"
echo ""
echo "🌐 API Gateway:"
echo "   API ID: $API_ID"
echo "   Base URL: https://$API_ID.execute-api.$AWS_REGION.amazonaws.com/prod"
echo ""
echo "📝 Next steps:"
echo "   1. Deploy API Gateway: aws apigateway create-deployment --rest-api-id $API_ID --stage-name prod"
echo "   2. Test: curl -X POST https://$API_ID.execute-api.$AWS_REGION.amazonaws.com/prod/news -H 'Content-Type: application/json' -d '{\"message\": \"Get me the latest news\"}'"
echo ""

# Cleanup
rm -rf lambda_package lambda_function.zip
