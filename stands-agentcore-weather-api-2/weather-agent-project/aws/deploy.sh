#!/bin/bash
# This script deploys the Weather Agent to AWS ECS Fargate using CloudFormation.

set -euo pipefail

PROJECT_NAME="WeatherAgent"
AWS_REGION="us-east-1" # Make sure this matches your desired region
ECR_REPO_NAME="${PROJECT_NAME}-repository"
ECS_CLUSTER_NAME="${PROJECT_NAME}-cluster"
CF_TEMPLATE_FILE="cloudformation-template.yaml"
TASK_DEFINITION_FILE="ecs-task-definition.json"

echo "Starting deployment for ${PROJECT_NAME} in region ${AWS_REGION}..."

# 1. Deploy CloudFormation stack to create ECR, ECS Cluster, CloudWatch Logs, and IAM Roles
echo "Deploying CloudFormation stack..."
aws cloudformation deploy \
  --template-file "$CF_TEMPLATE_FILE" \
  --stack-name "${PROJECT_NAME}-Infrastructure-Stack" \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides ProjectName="$PROJECT_NAME" \
  --region "$AWS_REGION" \
  --no-fail-on-empty-changeset

# Extract outputs from CloudFormation stack
ECR_REPOSITORY_URI=$(aws cloudformation describe-stacks \
  --stack-name "${PROJECT_NAME}-Infrastructure-Stack" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`ECRRepositoryUri`].OutputValue' \
  --output text)

ECS_TASK_EXECUTION_ROLE_ARN=$(aws cloudformation describe-stacks \
  --stack-name "${PROJECT_NAME}-Infrastructure-Stack" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`ECSTaskExecutionRoleArn`].OutputValue' \
  --output text)

LOG_GROUP_NAME=$(aws cloudformation describe-stacks \
  --stack-name "${PROJECT_NAME}-Infrastructure-Stack" \
  --region "$AWS_REGION" \
  --query 'Stacks[0].Outputs[?OutputKey==`LogGroupName`].OutputValue' \
  --output text)

echo "ECR Repository URI: ${ECR_REPOSITORY_URI}"
echo "ECS Task Execution Role ARN: ${ECS_TASK_EXECUTION_ROLE_ARN}"
echo "CloudWatch Log Group: ${LOG_GROUP_NAME}"

# 2. Authenticate Docker to ECR
echo "Authenticating Podman to ECR..."
aws ecr get-login-password --region "${AWS_REGION}" | podman login --username AWS --password-stdin "${ECR_REPOSITORY_URI%%/*}"

# 3. Build Docker image
echo "Building Docker image..."
# Navigate to the project root where Dockerfile and agent.py are located
(cd ../ && podman build -t "${PROJECT_NAME}-image" .)

# 4. Tag and push Docker image to ECR
echo "Tagging and pushing Docker image to ECR..."
podman tag "${PROJECT_NAME}-image":latest "${ECR_REPOSITORY_URI}":latest
podman push "${ECR_REPOSITORY_URI}":latest

# 5. Prepare and Register ECS Task Definition
echo "Preparing ECS Task Definition..."
# Read the base task definition
TASK_DEF_CONTENT=$(cat "${TASK_DEFINITION_FILE}")

# Substitute values
TASK_DEF_CONTENT=$(echo "${TASK_DEF_CONTENT}" | jq \
  --arg image_uri "${ECR_REPOSITORY_URI}:latest" \
  --arg execution_role_arn "${ECS_TASK_EXECUTION_ROLE_ARN}" \
  --arg aws_region "${AWS_REGION}" \
  --arg log_group "${LOG_GROUP_NAME}" \
  '.containerDefinitions[0].image = $image_uri | 
   .executionRoleArn = $execution_role_arn | 
   .taskRoleArn = $execution_role_arn | 
   .containerDefinitions[0].environment |= map(if .name == "AWS_REGION" then .value = $aws_region else . end) | 
   .containerDefinitions[0].logConfiguration.options["awslogs-group"] = $log_group |
   .containerDefinitions[0].logConfiguration.options["awslogs-region"] = $aws_region')

# Register new task definition
echo "Registering ECS Task Definition..."
REGISTER_TASK_OUTPUT=$(aws ecs register-task-definition \
  --cli-input-json "${TASK_DEF_CONTENT}" \
  --region "${AWS_REGION}")

TASK_DEFINITION_ARN=$(echo "${REGISTER_TASK_OUTPUT}" | jq -r '.taskDefinition.taskDefinitionArn')
echo "Registered Task Definition ARN: ${TASK_DEFINITION_ARN}"

# 6. Stop any existing tasks (to clear the error state)
echo "Checking for existing tasks..."
EXISTING_TASKS=$(aws ecs list-tasks \
  --cluster "${ECS_CLUSTER_NAME}" \
  --service-name "${PROJECT_NAME}-Service" \
  --region "${AWS_REGION}" \
  --query 'taskArns' \
  --output text 2>/dev/null || echo "")

if [ -n "$EXISTING_TASKS" ]; then
  echo "Stopping existing tasks..."
  for task in $EXISTING_TASKS; do
    aws ecs stop-task \
      --cluster "${ECS_CLUSTER_NAME}" \
      --task "$task" \
      --region "${AWS_REGION}" || true
  done
  echo "Waiting for tasks to stop..."
  sleep 10
fi

# 7. Create or Update ECS Service
echo "Creating/Updating ECS Service..."
aws ecs create-service \
  --cluster "${ECS_CLUSTER_NAME}" \
  --service-name "${PROJECT_NAME}-Service" \
  --task-definition "${TASK_DEFINITION_ARN}" \
  --desired-count 1 \
  --launch-type "FARGATE" \
  --network-configuration "awsvpcConfiguration={subnets=[subnet-086c034cb42bd2d6b,subnet-04c07482a558e5837],securityGroups=[sg-08a0923c1eeac5ad9],assignPublicIp=ENABLED}" \
  --region "${AWS_REGION}" 2>/dev/null || \
aws ecs update-service \
  --cluster "${ECS_CLUSTER_NAME}" \
  --service-name "${PROJECT_NAME}-Service" \
  --task-definition "${TASK_DEFINITION_ARN}" \
  --force-new-deployment \
  --region "${AWS_REGION}"

echo ""
echo "========================================="
echo "Deployment complete!"
echo "========================================="
echo "Service: ${PROJECT_NAME}-Service"
echo "Cluster: ${ECS_CLUSTER_NAME}"
echo "Log Group: ${LOG_GROUP_NAME}"
echo ""
echo "To check task status:"
echo "  aws ecs list-tasks --cluster ${ECS_CLUSTER_NAME} --region ${AWS_REGION}"
echo ""
echo "To view logs:"
echo "  aws logs tail ${LOG_GROUP_NAME} --follow --region ${AWS_REGION}"
echo "========================================="