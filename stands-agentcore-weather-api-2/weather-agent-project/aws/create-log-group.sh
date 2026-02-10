#!/bin/bash
# Simple fix using the known IAM role

set -e

PROJECT_NAME="WeatherAgent"
AWS_REGION="us-east-1"
LOG_GROUP_NAME="/ecs/${PROJECT_NAME}"

# From your earlier output, we know this role exists
ROLE_ARN="arn:aws:iam::992350137059:role/WeatherAgent-Infrastructure-St-ECSTaskExecutionRole-VKzghB4iErSO"
ROLE_NAME="WeatherAgent-Infrastructure-St-ECSTaskExecutionRole-VKzghB4iErSO"
ACCOUNT_ID="992350137059"

echo "========================================="
echo "Fixing CloudWatch Logs for ${PROJECT_NAME}"
echo "========================================="
echo ""

# Step 1: Verify log group exists
echo "Step 1: Verifying CloudWatch Log Group..."
aws logs describe-log-groups \
  --log-group-name-prefix "${LOG_GROUP_NAME}" \
  --region "${AWS_REGION}" \
  --query 'logGroups[0].logGroupName' \
  --output text

echo "✓ Log group exists: ${LOG_GROUP_NAME}"
echo ""

# Step 2: Verify role exists
echo "Step 2: Verifying IAM Role..."
aws iam get-role \
  --role-name "${ROLE_NAME}" \
  --query 'Role.RoleName' \
  --output text

echo "✓ Role exists: ${ROLE_NAME}"
echo ""

# Step 3: Add CloudWatch Logs policy to the role
echo "Step 3: Adding CloudWatch Logs policy..."
aws iam put-role-policy \
  --role-name "${ROLE_NAME}" \
  --policy-name CloudWatchLogsPolicy \
  --policy-document "{
    \"Version\": \"2012-10-17\",
    \"Statement\": [{
      \"Effect\": \"Allow\",
      \"Action\": [
        \"logs:CreateLogGroup\",
        \"logs:CreateLogStream\",
        \"logs:PutLogEvents\",
        \"logs:DescribeLogStreams\"
      ],
      \"Resource\": [
        \"arn:aws:logs:${AWS_REGION}:${ACCOUNT_ID}:log-group:${LOG_GROUP_NAME}\",
        \"arn:aws:logs:${AWS_REGION}:${ACCOUNT_ID}:log-group:${LOG_GROUP_NAME}:*\"
      ]
    }]
  }"

echo "✓ CloudWatch Logs policy added successfully!"
echo ""

# Step 4: List all policies on the role
echo "Step 4: Current IAM Role Policies:"
aws iam list-role-policies \
  --role-name "${ROLE_NAME}" \
  --output table

echo ""
echo "========================================="
echo "✓ Fix complete!"
echo "========================================="
echo ""
echo "Now force a new deployment to restart tasks with the updated permissions:"
echo ""
echo "  aws ecs update-service \\"
echo "    --cluster ${PROJECT_NAME}-cluster \\"
echo "    --service ${PROJECT_NAME}-Service \\"
echo "    --force-new-deployment \\"
echo "    --region ${AWS_REGION}"
echo ""