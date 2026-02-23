#!/bin/bash

# Configure EKS security groups for external access to Solr
# This script sets up ingress rules to allow traffic to the LoadBalancer

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
CLUSTER_NAME="${1:-eks-solr-cluster}"
AWS_REGION="${2:-us-east-1}"
PROFILE="${3:-default}"
ALLOW_CIDR="${4:-0.0.0.0/0}"  # Default allow from anywhere (RESTRICT for production)

echo -e "${BLUE}=========================================="
echo "EKS Security Group Configuration"
echo "==========================================${NC}"
echo ""

export AWS_PROFILE="$PROFILE"

# Verify prerequisites
if ! command -v aws &> /dev/null; then
    echo -e "${RED}[!] AWS CLI not found${NC}"
    exit 1
fi

# Get account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
echo -e "${YELLOW}[*] Account ID: $ACCOUNT_ID${NC}"

# Get cluster VPC information
echo -e "${YELLOW}[*] Retrieving cluster VPC information...${NC}"

# Get EKS cluster details
CLUSTER_INFO=$(aws eks describe-cluster \
    --name "$CLUSTER_NAME" \
    --region "$AWS_REGION" \
    --query 'cluster.resourcesVpcConfig' \
    2>/dev/null || echo "")

if [ -z "$CLUSTER_INFO" ]; then
    echo -e "${RED}[!] Could not find cluster $CLUSTER_NAME${NC}"
    exit 1
fi

# Extract security group IDs
SG_IDS=$(echo "$CLUSTER_INFO" | jq -r '.securityGroupIds[]' 2>/dev/null || true)

if [ -z "$SG_IDS" ]; then
    echo -e "${RED}[!] Could not retrieve security group IDs${NC}"
    echo "    Cluster may not be fully provisioned yet"
    exit 1
fi

echo -e "${GREEN}[✓] Security Group IDs:${NC}"
for sg in $SG_IDS; do
    echo "    $sg"
done
echo ""

# For each security group, add ingress rule for Solr port
echo -e "${YELLOW}[*] Configuring security groups for Solr access...${NC}"
echo "    Port: 8983 (Solr)"
echo "    From: $ALLOW_CIDR"
echo ""

for sg_id in $SG_IDS; do
    echo -e "${YELLOW}[*] Processing security group: $sg_id${NC}"
    
    # Get current rules to check if already exists
    EXISTING_RULE=$(aws ec2 describe-security-groups \
        --region "$AWS_REGION" \
        --group-ids "$sg_id" \
        --query "SecurityGroups[0].IpPermissions[?FromPort==\`8983\`].IpRanges[?CidrIp==\`$ALLOW_CIDR\`]" \
        --output json 2>/dev/null || echo "[]")
    
    if [ "$EXISTING_RULE" != "[]" ] && [ "$EXISTING_RULE" != "" ]; then
        echo -e "${GREEN}[✓] Ingress rule already exists${NC}"
    else
        echo -e "${YELLOW}[*] Adding ingress rule...${NC}"
        if aws ec2 authorize-security-group-ingress \
            --region "$AWS_REGION" \
            --group-id "$sg_id" \
            --protocol tcp \
            --port 8983 \
            --cidr "$ALLOW_CIDR" \
            --tag-specifications "ResourceType=security-group-rule,Tags=[{Key=Purpose,Value=solr},{Key=Cluster,Value=$CLUSTER_NAME}]" \
            2>/dev/null || true; then
            echo -e "${GREEN}[✓] Ingress rule added${NC}"
        else
            # Check if error is just duplicate rule
            if aws ec2 describe-security-groups \
                --region "$AWS_REGION" \
                --group-ids "$sg_id" \
                --query "SecurityGroups[0].IpPermissions[?FromPort==\`8983\` && IpRanges[?CidrIp==\`$ALLOW_CIDR\`]]" \
                --output json 2>/dev/null | grep -q "8983"; then
                echo -e "${GREEN}[✓] Rule already exists${NC}"
            else
                echo -e "${YELLOW}[!] Could not add rule (may already exist)${NC}"
            fi
        fi
    fi
done
echo ""

# Also allow 9983 for Solr advanced features
echo -e "${YELLOW}[*] Adding rule for Solr HTTPS (9983)...${NC}"

for sg_id in $SG_IDS; do
    # Check if already exists
    EXISTING_RULE=$(aws ec2 describe-security-groups \
        --region "$AWS_REGION" \
        --group-ids "$sg_id" \
        --query "SecurityGroups[0].IpPermissions[?FromPort==\`9983\`]" \
        --output json 2>/dev/null || echo "[]")
    
    if [ "$EXISTING_RULE" != "[]" ] && [ "$EXISTING_RULE" != "" ]; then
        echo -e "${GREEN}[✓] HTTPS rule already exists${NC}"
    else
        aws ec2 authorize-security-group-ingress \
            --region "$AWS_REGION" \
            --group-id "$sg_id" \
            --protocol tcp \
            --port 9983 \
            --cidr "$ALLOW_CIDR" \
            --tag-specifications "ResourceType=security-group-rule,Tags=[{Key=Purpose,Value=solr-https},{Key=Cluster,Value=$CLUSTER_NAME}]" \
            2>/dev/null || echo -e "${YELLOW}[!] HTTPS rule may already exist${NC}"
    fi
done
echo -e "${GREEN}[✓] HTTPS rule configured${NC}"
echo ""

# List the current rules
echo -e "${BLUE}Current Solr-related Ingress Rules:${NC}"
for sg_id in $SG_IDS; do
    echo ""
    echo "Security Group: $sg_id"
    aws ec2 describe-security-groups \
        --region "$AWS_REGION" \
        --group-ids "$sg_id" \
        --query "SecurityGroups[0].IpPermissions[?FromPort>=\`8983\` && FromPort<=\`9983\`]" \
        --output table 2>/dev/null || echo "    (No specific rules found)"
done
echo ""

# Get LoadBalancer informationecho -e "${YELLOW}[*] Retrieving LoadBalancer information...${NC}"
kubectl_context=$(kubectl config current-context 2>/dev/null || echo "")

if [ -n "$kubectl_context" ]; then
    LB_ENDPOINT=$(kubectl get svc solr-lb -n solr \
        -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' \
        2>/dev/null || echo "")
    
    LB_SG=$(kubectl get svc solr-lb -n solr \
        -o jsonpath='{.metadata.annotations.service\.beta\.kubernetes\.io/aws-load-balancer-security-groups}' \
        2>/dev/null || echo "")
    
    if [ -n "$LB_ENDPOINT" ]; then
        echo -e "${GREEN}[✓] LoadBalancer found:${NC}"
        echo "    Endpoint: $LB_ENDPOINT"
        echo "    Access: http://$LB_ENDPOINT:8983/solr"
        if [ -n "$LB_SG" ]; then
            echo "    Security Groups: $LB_SG"
        fi
    else
        echo -e "${YELLOW}[!] LoadBalancer not yet provisioned${NC}"
    fi
else
    echo -e "${YELLOW}[!] kubectl not configured; skipping LoadBalancer check${NC}"
fi
echo ""

# Display complete rules for all security groups
echo -e "${BLUE}All Ingress Rules (current state):${NC}"
for sg_id in $SG_IDS; do
    echo ""
    echo "Security Group: $sg_id"
    echo "---"
    aws ec2 describe-security-groups \
        --region "$AWS_REGION" \
        --group-ids "$sg_id" \
        --query 'SecurityGroups[0].IpPermissions[].[IpProtocol,FromPort,ToPort,IpRanges[].CidrIp]' \
        --output text | head -20
done
echo ""

# Summary
echo -e "${GREEN}=========================================="
echo "Security Group Configuration Complete"
echo "==========================================${NC}"
echo ""
echo -e "${BLUE}Configuration Summary:${NC}"
echo "  Cluster: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo "  Allow CIDR: $ALLOW_CIDR"
echo "  Solr HTTP Port: 8983"
echo "  Solr HTTPS Port: 9983"
echo ""

echo -e "${YELLOW}Important Security Notes:${NC}"
echo "  ⚠ Current config allows access from: $ALLOW_CIDR"
if [ "$ALLOW_CIDR" = "0.0.0.0/0" ]; then
    echo "  ⚠ WARNING: Allowing from anywhere is not recommended for production!"
    echo "  ⚠ Restrict to specific IPs or security groups"
fi
echo ""

echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Test connectivity:"
if [ -n "$LB_ENDPOINT" ]; then
    echo "     curl http://$LB_ENDPOINT:8983/solr/"
else
    echo "     Port-forward first, then curl http://localhost:8983/solr/"
    echo "     kubectl port-forward -n solr svc/solr-lb 8983:8983 &"
fi
echo ""
echo "  2. Restrict access (for production):"
echo "     bash $0 $CLUSTER_NAME $AWS_REGION $PROFILE <YOUR_IP>/32"
echo ""
echo "  3. View LoadBalancer endpoint:"
echo "     kubectl get svc solr-lb -n solr"
echo ""

