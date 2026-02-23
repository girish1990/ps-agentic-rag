#!/bin/bash

# Deploy Solr to EKS using eksctl
# This script deploys the EKS cluster and Solr using eksctl (AWS CLI)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/infra"

echo "=========================================="
echo "Solr EKS Deployment with eksctl"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME="${1:-eks-solr-cluster}"
AWS_REGION="${2:-us-east-1}"
PROFILE="${3:-default}"

echo -e "${BLUE}Configuration:${NC}"
echo "  Cluster Name: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo "  AWS Profile: $PROFILE"
echo ""

# Check prerequisites
echo -e "${YELLOW}[*] Checking prerequisites...${NC}"

# Check for eksctl
if ! command -v eksctl &> /dev/null; then
    echo -e "${RED}[!] eksctl is not installed.${NC}"
    echo "    Install with: brew install weaveworks/tap/eksctl"
    exit 1
fi
echo -e "${GREEN}[✓] eksctl installed: $(eksctl version)${NC}"

# Check for AWS CLI
if ! command -v aws &> /dev/null; then
    echo -e "${RED}[!] AWS CLI is not installed.${NC}"
    echo "    Install with: brew install awscli"
    exit 1
fi
echo -e "${GREEN}[✓] AWS CLI installed${NC}"

# Check for kubectl
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}[!] kubectl is not installed.${NC}"
    echo "    Install with: brew install kubectl"
    exit 1
fi
echo -e "${GREEN}[✓] kubectl installed${NC}"

# Test AWS credentials
echo -e "${YELLOW}[*] Testing AWS credentials...${NC}"
if ! aws sts get-caller-identity --profile "$PROFILE" --region "$AWS_REGION" > /dev/null 2>&1; then
    echo -e "${RED}[!] AWS credentials not valid or not configured.${NC}"
    echo "    Run: aws configure --profile $PROFILE"
    exit 1
fi
ACCOUNT_ID=$(aws sts get-caller-identity --profile "$PROFILE" --query 'Account' --output text)
echo -e "${GREEN}[✓] AWS credentials verified (Account: $ACCOUNT_ID)${NC}"
echo ""

# Check if cluster already exists
echo -e "${YELLOW}[*] Checking if cluster already exists...${NC}"
export AWS_PROFILE="$PROFILE"
if eksctl get cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" &>/dev/null; then
    echo -e "${YELLOW}[!] Cluster $CLUSTER_NAME already exists in $AWS_REGION${NC}"
    read -p "Do you want to delete and recreate it? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}[*] Deleting existing cluster...${NC}"
        eksctl delete cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" --wait
        echo -e "${GREEN}[✓] Cluster deleted${NC}"
    else
        echo -e "${YELLOW}[*] Using existing cluster${NC}"
        kubectl config use-context "$CLUSTER_NAME.$AWS_REGION.eksctl.io"
        echo "Skipping to Solr deployment..."
        goto_solr_deploy=true
    fi
fi

if [ "$goto_solr_deploy" != true ]; then
    # Create the EKS cluster with eksctl
    echo -e "${YELLOW}[*] Creating EKS cluster with eksctl...${NC}"
    echo -e "${YELLOW}    This will take approximately 15-20 minutes${NC}"
    echo ""
    
    # Use AWS_PROFILE environment variable for eksctl
    export AWS_PROFILE="$PROFILE"
    
    eksctl create cluster \
        -f "$INFRA_DIR/eks-cluster-config.yaml"
    
    echo -e "${GREEN}[✓] EKS cluster created successfully${NC}"
    echo ""
fi

# Update kubeconfig
echo -e "${YELLOW}[*] Updating kubeconfig...${NC}"
eksctl utils write-kubeconfig \
    --cluster="$CLUSTER_NAME" \
    --region="$AWS_REGION" \
    --profile="$PROFILE" \
    --set-kubeconfig-context=true

echo -e "${GREEN}[✓] Kubeconfig updated${NC}"
echo ""

# Verify cluster access
echo -e "${YELLOW}[*] Verifying cluster access...${NC}"
kubectl cluster-info
echo -e "${GREEN}[✓] Connected to cluster${NC}"
echo ""

# Check EBS CSI Driver
echo -e "${YELLOW}[*] Verifying EBS CSI Driver...${NC}"
EBS_ADDON=$(eksctl get addons --cluster "$CLUSTER_NAME" --region "$AWS_REGION" 2>/dev/null | grep aws-ebs-csi-driver || true)
if [ -n "$EBS_ADDON" ]; then
    echo -e "${GREEN}[✓] EBS CSI Driver add-on is installed${NC}"
else
    echo -e "${YELLOW}[!] Installing EBS CSI Driver add-on...${NC}"
    eksctl create addon \
        --name aws-ebs-csi-driver \
        --cluster "$CLUSTER_NAME" \
        --region "$AWS_REGION" \
        --profile "$PROFILE" \
        --service-account-role-arn "arn:aws:iam::$ACCOUNT_ID:role/eksctl-aws-ebs-csi-driver-role"
    echo -e "${GREEN}[✓] EBS CSI Driver add-on installed${NC}"
fi
echo ""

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
echo -e "${YELLOW}[*] Waiting for Solr pod to be ready...${NC}"
echo -e "${YELLOW}    This typically takes 2-5 minutes${NC}"
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s || {
    echo -e "${YELLOW}[!] Pod not ready, checking status...${NC}"
    kubectl describe pod solr-0 -n solr
    exit 1
}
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
    if [ $((i % 10)) -eq 0 ]; then
        echo -e "${YELLOW}[*] Waiting for LoadBalancer... ($i/60)${NC}"
    fi
    sleep 2
done

# Test connectivity
echo -e "${YELLOW}[*] Testing Solr connectivity...${NC}"
if [ -n "$LB_ENDPOINT" ]; then
    sleep 5  # Give LB a few seconds
    if curl -s "http://$LB_ENDPOINT:8983/solr/" > /dev/null 2>&1; then
        echo -e "${GREEN}[✓] Solr is responding${NC}"
    else
        echo -e "${YELLOW}[!] LoadBalancer is responding, but Solr may still be starting${NC}"
    fi
fi
echo ""

# Display information
echo -e "${GREEN}=========================================="
echo "Deployment Complete!"
echo "==========================================${NC}"
echo ""

echo -e "${BLUE}Cluster Information:${NC}"
echo "  Cluster Name: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo "  Kubernetes Version: $(kubectl version --short 2>/dev/null | grep Server | awk '{print $NF}' || echo 'N/A')"
echo ""

if [ -n "$LB_ENDPOINT" ]; then
    echo -e "${GREEN}Solr Access:${NC}"
    echo "  Web UI:  http://$LB_ENDPOINT:8983/solr"
    echo "  API:     http://$LB_ENDPOINT:8983/solr/api"
    echo ""
fi

echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Verify deployment:"
echo "     kubectl get all -n solr"
echo ""
echo "  2. View pod logs:"
echo "     kubectl logs solr-0 -n solr -f"
echo ""
echo "  3. Create a test collection:"
if [ -n "$LB_ENDPOINT" ]; then
    echo "     curl 'http://$LB_ENDPOINT:8983/solr/admin/collections?action=CREATE&name=test&numShards=1&replicationFactor=1'"
else
    echo "     kubectl port-forward solr-0 8983:8983 -n solr &"
    echo "     curl 'http://localhost:8983/solr/admin/collections?action=CREATE&name=test&numShards=1&replicationFaction=1'"
fi
echo ""
echo "  4. Setup monitoring:"
echo "     kubectl top pods -n solr"
echo ""
echo "  5. Run tests:"
echo "     See docs/TESTING_GUIDE.md"
echo ""

echo -e "${YELLOW}Cluster Management:${NC}"
echo "  View nodes:"
echo "    eksctl get nodegroup --cluster $CLUSTER_NAME --region $AWS_REGION"
echo ""
echo "  View add-ons:"
echo "    eksctl get addons --cluster $CLUSTER_NAME --region $AWS_REGION"
echo ""
echo "  Delete cluster (when done):"
echo "    eksctl delete cluster --name $CLUSTER_NAME --region $AWS_REGION"
echo ""
