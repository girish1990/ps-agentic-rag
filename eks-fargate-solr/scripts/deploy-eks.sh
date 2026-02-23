#!/bin/bash

# Deploy Solr to EKS using CloudFormation
# This script deploys the infrastructure and then deploys Solr on EKS

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/infra"

echo "=========================================="
echo "Solr EKS Deployment Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME="${1:-eks-solr}"
AWS_REGION="${2:-us-east-1}"
PROFILE="${3:-default}"

# Check prerequisites
echo -e "${YELLOW}[*] Checking prerequisites...${NC}"
command -v aws &> /dev/null || { echo -e "${RED}[!] AWS CLI is not installed. Please install AWS CLI.${NC}"; exit 1; }
command -v kubectl &> /dev/null || { echo -e "${RED}[!] kubectl is not installed. Please install kubectl.${NC}"; exit 1; }

# Test AWS credentials
echo -e "${YELLOW}[*] Testing AWS credentials...${NC}"
aws --profile "$PROFILE" sts get-caller-identity --region "$AWS_REGION" > /dev/null 2>&1 || { echo -e "${RED}[!] AWS credentials not configured properly.${NC}"; exit 1; }
echo -e "${GREEN}[✓] AWS credentials verified${NC}"
echo ""

# Deploy VPC Stack
echo -e "${YELLOW}[*] Deploying VPC stack...${NC}"
aws cloudformation deploy \
  --template-file "$INFRA_DIR/01-vpc.yaml" \
  --stack-name "$PROJECT_NAME-vpc" \
  --parameter-overrides ProjectName="$PROJECT_NAME" \
  --region "$AWS_REGION" \
  --profile "$PROFILE" \
  --no-fail-on-empty-changeset \
  --capabilities CAPABILITY_IAM

echo -e "${GREEN}[✓] VPC stack deployed${NC}"
echo ""

# Deploy EKS Cluster Stack
echo -e "${YELLOW}[*] Deploying EKS cluster stack (this may take 15-20 minutes)...${NC}"
aws cloudformation deploy \
  --template-file "$INFRA_DIR/02-eks-cluster.yaml" \
  --stack-name "$PROJECT_NAME-cluster" \
  --parameter-overrides ProjectName="$PROJECT_NAME" EKSVersion="1.28" \
  --region "$AWS_REGION" \
  --profile "$PROFILE" \
  --no-fail-on-empty-changeset \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo -e "${GREEN}[✓] EKS cluster stack deployed${NC}"
echo ""

# Wait a bit for cluster to be fully ready
echo -e "${YELLOW}[*] Waiting for cluster to stabilize...${NC}"
sleep 30

# Get cluster info
echo -e "${YELLOW}[*] Retrieving cluster information...${NC}"
CLUSTER_NAME=$(aws cloudformation describe-stacks \
  --stack-name "$PROJECT_NAME-cluster" \
  --query 'Stacks[0].Outputs[?OutputKey==`ClusterName`].OutputValue' \
  --output text \
  --region "$AWS_REGION" \
  --profile "$PROFILE")

echo -e "${GREEN}[✓] Cluster name: $CLUSTER_NAME${NC}"
echo ""

# Update kubeconfig
echo -e "${YELLOW}[*] Updating kubeconfig...${NC}"
aws eks update-kubeconfig \
  --name "$CLUSTER_NAME" \
  --region "$AWS_REGION" \
  --profile "$PROFILE"
echo -e "${GREEN}[✓] Kubeconfig updated${NC}"
echo ""

# Verify cluster access
echo -e "${YELLOW}[*] Verifying cluster access...${NC}"
kubectl cluster-info
echo -e "${GREEN}[✓] Connected to cluster${NC}"
echo ""

# Deploy EBS CSI Add-on Stack
echo -e "${YELLOW}[*] Deploying EBS CSI Driver add-on...${NC}"
aws cloudformation deploy \
  --template-file "$INFRA_DIR/03-ebs-csi-addon.yaml" \
  --stack-name "$PROJECT_NAME-ebs-csi" \
  --parameter-overrides ProjectName="$PROJECT_NAME" \
  --region "$AWS_REGION" \
  --profile "$PROFILE" \
  --no-fail-on-empty-changeset \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo -e "${GREEN}[✓] EBS CSI Driver add-on deployed${NC}"
echo ""

# Wait for add-on to be active
echo -e "${YELLOW}[*] Waiting for EBS CSI Driver to be active...${NC}"
sleep 30

# Deploy Solr manifests
echo -e "${YELLOW}[*] Creating Solr namespace...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-namespace.yaml"
echo -e "${GREEN}[✓] Namespace created${NC}"
echo ""

echo -e "${YELLOW}[*] Deploying storage configuration...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-storage.yaml"
echo -e "${GREEN}[✓] Storage configured${NC}"
echo ""

echo -e "${YELLOW}[*] Deploying ConfigMap...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-configmap.yaml"
echo -e "${GREEN}[✓] ConfigMap deployed${NC}"
echo ""

echo -e "${YELLOW}[*] Deploying Solr StatefulSet...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-statefulset.yaml"
echo -e "${GREEN}[✓] StatefulSet deployed${NC}"
echo ""

# Wait for Solr pod to be ready
echo -e "${YELLOW}[*] Waiting for Solr pod to be ready (this may take several minutes)...${NC}"
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s || true
echo -e "${GREEN}[✓] Solr pod is ready${NC}"
echo ""

# Get LoadBalancer endpoint
echo -e "${YELLOW}[*] Retrieving LoadBalancer endpoint...${NC}"
LB_ENDPOINT=""
for i in {1..60}; do
    LB_ENDPOINT=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
    if [ -n "$LB_ENDPOINT" ]; then
        break
    fi
    echo -e "${YELLOW}[*] Waiting for LoadBalancer endpoint... ($i/60)${NC}"
    sleep 2
done

echo ""
echo -e "${GREEN}=========================================="
echo "Deployment Complete!"
echo "==========================================${NC}"
echo ""
echo -e "${GREEN}Cluster Information:${NC}"
echo "  Cluster Name: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo ""
if [ -n "$LB_ENDPOINT" ]; then
    echo -e "${GREEN}Solr is accessible at:${NC}"
    echo "  Web UI: http://$LB_ENDPOINT:8983/solr"
    echo "  API: http://$LB_ENDPOINT:8983/solr/api"
else
    echo -e "${YELLOW}[!] LoadBalancer endpoint not yet available.${NC}"
    echo "    Run the following command to get it:"
    echo "    kubectl get svc solr-lb -n solr"
fi
echo ""

# Display pod information
echo -e "${GREEN}Pod Status:${NC}"
kubectl get pods -n solr
echo ""

echo -e "${YELLOW}To verify the deployment:${NC}"
echo "  kubectl get all -n solr"
echo "  kubectl describe pod solr-0 -n solr"
echo "  kubectl logs solr-0 -n solr"
echo ""

echo -e "${YELLOW}To create a test collection:${NC}"
if [ -n "$LB_ENDPOINT" ]; then
    echo "  curl 'http://$LB_ENDPOINT:8983/solr/admin/collections?action=CREATE&name=test&numShards=1&replicationFactor=1'"
fi
echo ""

echo -e "${YELLOW}To clean up the entire deployment:${NC}"
echo "  kubectl delete namespace solr"
echo "  aws cloudformation delete-stack --stack-name $PROJECT_NAME-ebs-csi --region $AWS_REGION --profile $PROFILE"
echo "  aws cloudformation delete-stack --stack-name $PROJECT_NAME-cluster --region $AWS_REGION --profile $PROFILE"
echo "  aws cloudformation delete-stack --stack-name $PROJECT_NAME-vpc --region $AWS_REGION --profile $PROFILE"
echo ""
