#!/bin/bash

# Setup EBS CSI Driver IAM role for IRSA (IAM Roles for Service Accounts)
# This script properly configures the OIDC provider and creates the IAM role

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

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

echo -e "${BLUE}=========================================="
echo "EBS CSI Driver IAM Setup"
echo "==========================================${NC}"
echo ""

# Verify prerequisites
echo -e "${YELLOW}[*] Verifying prerequisites...${NC}"

if ! command -v aws &> /dev/null; then
    echo -e "${RED}[!] AWS CLI not found${NC}"
    exit 1
fi
echo -e "${GREEN}[✓] AWS CLI found${NC}"

if ! command -v eksctl &> /dev/null; then
    echo -e "${RED}[!] eksctl not found${NC}"
    exit 1
fi
echo -e "${GREEN}[✓] eksctl found${NC}"

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}[!] kubectl not found${NC}"
    exit 1
fi
echo -e "${GREEN}[✓] kubectl found${NC}"

echo ""

# Export AWS profile
export AWS_PROFILE="$PROFILE"

# Get AWS Account ID
echo -e "${YELLOW}[*] Getting AWS Account ID...${NC}"
ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
echo -e "${GREEN}[✓] Account ID: $ACCOUNT_ID${NC}"
echo ""

# Get EKS cluster OIDC ID
echo -e "${YELLOW}[*] Retrieving cluster OIDC ID...${NC}"
OIDC_ID=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" \
    --query 'cluster.identity.oidc.issuer' --output text | cut -d'/' -f5)

if [ -z "$OIDC_ID" ]; then
    echo -e "${RED}[!] Could not retrieve OIDC ID. Is the cluster name correct?${NC}"
    exit 1
fi
echo -e "${GREEN}[✓] OIDC ID: $OIDC_ID${NC}"
echo ""

# Get or create OIDC provider
echo -e "${YELLOW}[*] Checking OIDC provider...${NC}"
OIDC_PROVIDER="arn:aws:iam::$ACCOUNT_ID:oidc-provider/oidc.eks.$AWS_REGION.amazonaws.com/id/$OIDC_ID"

# Check if OIDC provider exists
if aws iam list-open-id-connect-providers --query "OpenIDConnectProviderList[?Arn=='$OIDC_PROVIDER'].Arn" --output text | grep -q "$OIDC_ID"; then
    echo -e "${GREEN}[✓] OIDC provider already exists${NC}"
else
    echo -e "${YELLOW}[!] OIDC provider does not exist. Creating...${NC}"
    # This should already be created when eksctl deploys with withOIDC: true
    echo -e "${YELLOW}[*] Verifying via eksctl...${NC}"
    if eksctl utils associate-iam-oidc-provider --cluster="$CLUSTER_NAME" --region="$AWS_REGION" --approve; then
        echo -e "${GREEN}[✓] OIDC provider created/verified${NC}"
    else
        echo -e "${YELLOW}[!] OIDC provider verification completed${NC}"
    fi
fi
echo ""

# Create IAM role for EBS CSI Driver
echo -e "${YELLOW}[*] Creating IAM role for EBS CSI Driver...${NC}"

ROLE_NAME="eksctl-$CLUSTER_NAME-ebs-csi-driver-role"

# Check if role already exists
if aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
    echo -e "${YELLOW}[!] Role $ROLE_NAME already exists${NC}"
    read -p "Do you want to update the trust policy? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}[*] Skipping role update${NC}"
        ROLE_ARN=$(aws iam get-role --role-name "$ROLE_NAME" --query 'Role.Arn' --output text)
        echo -e "${GREEN}[✓] Role ARN: $ROLE_ARN${NC}"
        echo ""
        goto_sa_check=true
    fi
fi

if [ "$goto_sa_check" != true ]; then
    # Create trust policy document
    TRUST_POLICY=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::$ACCOUNT_ID:oidc-provider/oidc.eks.$AWS_REGION.amazonaws.com/id/$OIDC_ID"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "oidc.eks.$AWS_REGION.amazonaws.com/id/$OIDC_ID:sub": "system:serviceaccount:kube-system:ebs-csi-controller-sa",
          "oidc.eks.$AWS_REGION.amazonaws.com/id/$OIDC_ID:aud": "sts.amazonaws.com"
        }
      }
    }
  ]
}
EOF
)

    # Create or update the role
    if aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
        echo -e "${YELLOW}[*] Updating trust policy for existing role...${NC}"
        aws iam update-assume-role-policy \
            --role-name "$ROLE_NAME" \
            --policy-document "$TRUST_POLICY"
        echo -e "${GREEN}[✓] Trust policy updated${NC}"
    else
        echo -e "${YELLOW}[*] Creating new role...${NC}"
        aws iam create-role \
            --role-name "$ROLE_NAME" \
            --assume-role-policy-document "$TRUST_POLICY" \
            --tags Key=Cluster,Value="$CLUSTER_NAME" Key=Component,Value=ebs-csi
        echo -e "${GREEN}[✓] Role created${NC}"
    fi

    # Attach the EBS CSI Driver policy
    echo -e "${YELLOW}[*] Attaching IAM policy...${NC}"
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy
    echo -e "${GREEN}[✓] Policy attached${NC}"

    # Get role ARN
    ROLE_ARN=$(aws iam get-role --role-name "$ROLE_NAME" --query 'Role.Arn' --output text)
    echo -e "${GREEN}[✓] Role ARN: $ROLE_ARN${NC}"
    echo ""
fi

# Verify/Create ServiceAccount
echo -e "${YELLOW}[*] Checking EBS CSI ServiceAccount...${NC}"

if kubectl get serviceaccount ebs-csi-controller-sa -n kube-system 2>/dev/null; then
    echo -e "${YELLOW}[!] ServiceAccount already exists${NC}"
    # Update the annotation
    kubectl annotate serviceaccount ebs-csi-controller-sa -n kube-system \
        "eks.amazonaws.com/role-arn=$ROLE_ARN" \
        --overwrite
    echo -e "${GREEN}[✓] ServiceAccount annotation updated${NC}"
else
    echo -e "${YELLOW}[!] ServiceAccount not found. Creating via eksctl...${NC}"
    eksctl create iamserviceaccount \
        --cluster "$CLUSTER_NAME" \
        --region "$AWS_REGION" \
        --name ebs-csi-controller-sa \
        --namespace kube-system \
        --role-type attachment \
        --attach-policy-arn arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy \
        --override-existing-serviceaccounts \
        --approve
    echo -e "${GREEN}[✓] ServiceAccount created${NC}"
fi
echo ""

# Restart EBS CSI Driver deployment to pick up new IAM role
echo -e "${YELLOW}[*] Restarting EBS CSI Driver pods...${NC}"
kubectl rollout restart deployment ebs-csi-controller -n kube-system || echo -e "${YELLOW}[!] Deployment not found, creating EBS CSI addon...${NC}"

# Wait for rollout if deployment exists
if kubectl get deployment ebs-csi-controller -n kube-system 2>/dev/null; then
    kubectl rollout status deployment ebs-csi-controller -n kube-system --timeout=300s
    echo -e "${GREEN}[✓] EBS CSI Controller restarted${NC}"
else
    echo -e "${YELLOW}[*] Installing EBS CSI Driver addon via eksctl...${NC}"
    eksctl create addon \
        --name aws-ebs-csi-driver \
        --cluster "$CLUSTER_NAME" \
        --region "$AWS_REGION" \
        --service-account-role-arn "$ROLE_ARN" \
        --force
    echo -e "${GREEN}[✓] EBS CSI Driver addon installed${NC}"
fi
echo ""

# Verify EBS CSI Driver is running
echo -e "${YELLOW}[*] Verifying EBS CSI Driver pods...${NC}"
echo "EBS CSI Controller Pods:"
kubectl get pods -n kube-system -l app=ebs-csi-controller
echo ""
echo "EBS CSI Node Pods:"
kubectl get pods -n kube-system -l app=ebs-csi-node
echo ""

# Test IAM role assumption
echo -e "${YELLOW}[*] Testing IAM role assumption...${NC}"
if kubectl get pod -n kube-system -l app=ebs-csi-controller -o jsonpath='{.items[0].metadata.name}' 2>/dev/null | grep -q ebs; then
    POD_NAME=$(kubectl get pod -n kube-system -l app=ebs-csi-controller -o jsonpath='{.items[0].metadata.name}')
    echo "Testing with pod: $POD_NAME"
    
    # Check if pod can assume the role (check AWS_ROLE_ARN env var in pod)
    if kubectl exec -n kube-system "$POD_NAME" -- env | grep -q "AWS_ROLE_ARN"; then
        echo -e "${GREEN}[✓] IAM role is being assumed by the pod${NC}"
    else
        echo -e "${YELLOW}[!] Could not verify role assumption (may still work)${NC}"
    fi
else
    echo -e "${YELLOW}[*] EBS CSI pods not ready yet${NC}"
fi
echo ""

# Display configuration
echo -e "${GREEN}=========================================="
echo "EBS CSI IAM Configuration Complete!"
echo "==========================================${NC}"
echo ""
echo -e "${BLUE}Configuration Summary:${NC}"
echo "  Cluster Name: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo "  Account ID: $ACCOUNT_ID"
echo "  OIDC ID: $OIDC_ID"
echo "  IAM Role: $ROLE_NAME"
echo "  IAM Role ARN: $ROLE_ARN"
echo ""

echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Verify StorageClass:"
echo "     kubectl get storageclass"
echo ""
echo "  2. Verify PersistentVolumeClaim:"
echo "     kubectl get pvc -n solr"
echo ""
echo "  3. Check for any EBS volumes:"
echo "     aws ec2 describe-volumes --region $AWS_REGION"
echo ""
echo "  4. Test persistent storage:"
echo "     bash $SCRIPT_DIR/test-ebs-persistence.sh"
echo ""
echo -e "${YELLOW}Troubleshooting:${NC}"
echo "  View EBS CSI logs:"
echo "    kubectl logs -n kube-system -l app=ebs-csi-controller -f"
echo ""
echo "  Describe PVC:"
echo "    kubectl describe pvc solr-data-pvc -n solr"
echo ""

