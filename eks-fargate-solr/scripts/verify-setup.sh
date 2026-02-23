#!/bin/bash

# Validation script to verify all components are properly configured
# Run this after completing the setup to verify everything is working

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

echo -e "${BLUE}=========================================="
echo "EKS Solr Deployment Verification"
echo "==========================================${NC}"
echo ""

export AWS_PROFILE="$PROFILE"

CHECKS_PASSED=0
CHECKS_FAILED=0

# Helper functions
check_pass() {
    echo -e "${GREEN}[✓]${NC} $1"
    ((CHECKS_PASSED++))
}

check_fail() {
    echo -e "${RED}[✗]${NC} $1"
    ((CHECKS_FAILED++))
}

check_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

# ============================================
# 1. EKS Cluster
# ============================================
echo -e "${BLUE}1. EKS Cluster${NC}"
echo "---"

if eksctl get cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" &>/dev/null; then
    check_pass "Cluster exists: $CLUSTER_NAME"
    
    # Check cluster is active
    STATUS=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" \
        --query 'cluster.status' --output text)
    if [ "$STATUS" = "ACTIVE" ]; then
        check_pass "Cluster status: ACTIVE"
    else
        check_fail "Cluster status is: $STATUS (expected: ACTIVE)"
    fi
else
    check_fail "Cluster not found: $CLUSTER_NAME"
fi

# Check nodes exist
NODE_COUNT=$(kubectl get nodes --no-headers 2>/dev/null | wc -l || echo "0")
if [ "$NODE_COUNT" -gt "0" ]; then
    check_pass "Nodes exist (count: $NODE_COUNT)"
else
    check_warn "No nodes found (Fargate only cluster?)"
fi

echo ""

# ============================================
# 2. EBS CSI Driver
# ============================================
echo -e "${BLUE}2. EBS CSI Driver${NC}"
echo "---"

# Check addon is installed
EBS_ADDON=$(eksctl get addons --cluster "$CLUSTER_NAME" --region "$AWS_REGION" 2>/dev/null | grep aws-ebs-csi-driver || true)
if [ -n "$EBS_ADDON" ]; then
    check_pass "EBS CSI addon is installed"
else
    check_fail "EBS CSI addon not found"
fi

# Check controller pods are running
CONTROLLER_PODS=$(kubectl get pods -n kube-system -l app=ebs-csi-controller --no-headers 2>/dev/null | wc -l || echo "0")
if [ "$CONTROLLER_PODS" -gt "0" ]; then
    check_pass "EBS CSI Controller pods running (count: $CONTROLLER_PODS)"
else
    check_fail "EBS CSI Controller pods not found"
fi

# Check node pods are running
NODE_PODS=$(kubectl get pods -n kube-system -l app=ebs-csi-node --no-headers 2>/dev/null | wc -l || echo "0")
if [ "$NODE_PODS" -gt "0" ]; then
    check_pass "EBS CSI Node pods running (count: $NODE_PODS)"
else
    check_warn "EBS CSI Node pods not found (expected on Fargate)"
fi

echo ""

# ============================================
# 3. IAM Configuration
# ============================================
echo -e "${BLUE}3. IAM Configuration${NC}"
echo "---"

# Get account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text 2>/dev/null)
if [ -n "$ACCOUNT_ID" ]; then
    check_pass "AWS credentials valid (Account: $ACCOUNT_ID)"
else
    check_fail "Could not verify AWS credentials"
fi

# Check OIDC provider
OIDC_ID=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" \
    --query 'cluster.identity.oidc.issuer' --output text 2>/dev/null | cut -d'/' -f5 || echo "")
if [ -n "$OIDC_ID" ]; then
    check_pass "OIDC provider configured (ID: $OIDC_ID)"
    
    # Verify it exists in IAM
    OIDC_PROVIDERS=$(aws iam list-open-id-connect-providers 2>/dev/null | grep -c "$OIDC_ID" || true)
    if [ "$OIDC_PROVIDERS" -gt "0" ]; then
        check_pass "OIDC provider exists in IAM"
    else
        check_fail "OIDC provider not found in IAM"
    fi
else
    check_fail "OIDC provider not configured on cluster"
fi

# Check IAM role for EBS CSI
ROLE_NAME="eksctl-$CLUSTER_NAME-ebs-csi-driver-role"
if aws iam get-role --role-name "$ROLE_NAME" &>/dev/null; then
    check_pass "EBS CSI IAM role exists: $ROLE_NAME"
    
    # Check role has correct policy attached
    POLICIES=$(aws iam list-attached-role-policies --role-name "$ROLE_NAME" 2>/dev/null | grep -c "AmazonEBSCSIDriverPolicy" || true)
    if [ "$POLICIES" -gt "0" ]; then
        check_pass "EBS CSI policy is attached to role"
    else
        check_fail "EBS CSI policy not attached to role"
    fi
else
    check_fail "EBS CSI IAM role not found: $ROLE_NAME"
fi

# Check ServiceAccount has role annotation
SA_ROLE=$(kubectl get sa -n kube-system ebs-csi-controller-sa -o jsonpath='{.metadata.annotations.eks\.amazonaws\.com/role-arn}' 2>/dev/null || echo "")
if [ -n "$SA_ROLE" ]; then
    check_pass "ServiceAccount has role annotation"
else
    check_warn "ServiceAccount role annotation not found (may still work)"
fi

echo ""

# ============================================
# 4. Storage Configuration
# ============================================
echo -e "${BLUE}4. Storage Configuration${NC}"
echo "---"

# Check StorageClass
if kubectl get storageclass ebs-sc &>/dev/null; then
    check_pass "StorageClass 'ebs-sc' exists"
    
    # Check provisioner
    PROVISIONER=$(kubectl get storageclass ebs-sc -o jsonpath='{.provisioner}')
    if [ "$PROVISIONER" = "ebs.csi.aws.com" ]; then
        check_pass "StorageClass uses EBS CSI provisioner"
    else
        check_fail "StorageClass uses wrong provisioner: $PROVISIONER"
    fi
else
    check_fail "StorageClass 'ebs-sc' not found"
fi

# Check PVC
if kubectl get pvc solr-data-pvc -n solr 2>/dev/null; then
    PVC_STATUS=$(kubectl get pvc solr-data-pvc -n solr -o jsonpath='{.status.phase}')
    if [ "$PVC_STATUS" = "Bound" ]; then
        check_pass "PVC 'solr-data-pvc' is Bound"
    else
        check_warn "PVC 'solr-data-pvc' status is: $PVC_STATUS"
    fi
else
    check_warn "PVC 'solr-data-pvc' not found in solr namespace"
fi

# Check PV exists
PV_COUNT=$(kubectl get pv --no-headers 2>/dev/null | wc -l || echo "0")
if [ "$PV_COUNT" -gt "0" ]; then
    check_pass "Persistent Volumes exist (count: $PV_COUNT)"
else
    check_warn "No Persistent Volumes found"
fi

echo ""

# ============================================
# 5. Solr Deployment
# ============================================
echo -e "${BLUE}5. Solr Deployment${NC}"
echo "---"

# Check namespace
if kubectl get namespace solr &>/dev/null; then
    check_pass "Solr namespace exists"
else
    check_warn "Solr namespace not found"
fi

# Check StatefulSet
if kubectl get statefulset solr -n solr 2>/dev/null; then
    check_pass "Solr StatefulSet exists"
    
    # Check desired vs ready
    DESIRED=$(kubectl get statefulset solr -n solr -o jsonpath='{.spec.replicas}')
    READY=$(kubectl get statefulset solr -n solr -o jsonpath='{.status.readyReplicas}' || echo "0")
    
    if [ "$DESIRED" = "$READY" ]; then
        check_pass "Solr replicas ready ($READY/$DESIRED)"
    else
        check_warn "Solr replicas: ready=$READY, desired=$DESIRED"
    fi
else
    check_warn "Solr StatefulSet not found"
fi

# Check Solr pod
SOLR_POD=$(kubectl get pod -n solr -l app=solr -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
if [ -n "$SOLR_POD" ]; then
    POD_STATUS=$(kubectl get pod "$SOLR_POD" -n solr -o jsonpath='{.status.phase}')
    if [ "$POD_STATUS" = "Running" ]; then
        check_pass "Solr pod is Running: $SOLR_POD"
    else
        check_warn "Solr pod status is: $POD_STATUS"
    fi
else
    check_warn "Solr pod not found"
fi

# Check service
if kubectl get svc solr-lb -n solr 2>/dev/null; then
    check_pass "Solr LoadBalancer service exists"
    
    # Check endpoint
    LB_ENDPOINT=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
    if [ -n "$LB_ENDPOINT" ]; then
        check_pass "LoadBalancer endpoint assigned: $LB_ENDPOINT"
    else
        check_warn "LoadBalancer endpoint not yet assigned"
    fi
else
    check_warn "Solr LoadBalancer service not found"
fi

echo ""

# ============================================
# 6. Security Groups
# ============================================
echo -e "${BLUE}6. Security Groups${NC}"
echo "---"

# Get cluster security groups
CLUSTER_SG=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" \
    --query 'cluster.resourcesVpcConfig.securityGroupIds[0]' --output text 2>/dev/null || echo "")

if [ -n "$CLUSTER_SG" ]; then
    check_pass "Cluster security group: $CLUSTER_SG"
    
    # Check for Solr port rules
    SOLR_RULES=$(aws ec2 describe-security-groups --region "$AWS_REGION" \
        --group-ids "$CLUSTER_SG" \
        --query 'SecurityGroups[0].IpPermissions[?FromPort==`8983`]' \
        --output json 2>/dev/null | grep -c "8983" || true)
    
    if [ "$SOLR_RULES" -gt "0" ]; then
        check_pass "Solr ingress rule (8983) configured"
    else
        check_warn "Solr ingress rule (8983) not found"
    fi
else
    check_warn "Could not retrieve cluster security group"
fi

echo ""

# ============================================
# 7. CloudWatch Monitoring
# ============================================
echo -e "${BLUE}7. CloudWatch Monitoring${NC}"
echo "---"

# Check log groups
SOLR_LOG_GROUP="/aws/eks/$CLUSTER_NAME/solr"
if aws logs describe-log-groups --region "$AWS_REGION" \
    --log-group-name-prefix "$SOLR_LOG_GROUP" 2>/dev/null | grep -q "$SOLR_LOG_GROUP"; then
    check_pass "CloudWatch log group exists: $SOLR_LOG_GROUP"
else
    check_warn "CloudWatch log group not found: $SOLR_LOG_GROUP"
fi

# Check CloudWatch agent
CW_PODS=$(kubectl get pods -n amazon-cloudwatch -l app=cloudwatch-agent --no-headers 2>/dev/null | wc -l || echo "0")
if [ "$CW_PODS" -gt "0" ]; then
    check_pass "CloudWatch agent pods running (count: $CW_PODS)"
else
    check_warn "CloudWatch agent pods not found"
fi

# Check alarms
ALARMS=$(aws cloudwatch describe-alarms --region "$AWS_REGION" \
    --query "MetricAlarms[?contains(AlarmName, \`solr\`)].AlarmName" \
    --output text 2>/dev/null | wc -w || echo "0")

if [ "$ALARMS" -gt "0" ]; then
    check_pass "CloudWatch alarms configured (count: $ALARMS)"
else
    check_warn "No CloudWatch alarms found for solr"
fi

echo ""

# ============================================
# 8. Summary
# ============================================
TOTAL=$((CHECKS_PASSED + CHECKS_FAILED))

echo -e "${BLUE}=========================================="
echo "Verification Summary"
echo "==========================================${NC}"
echo ""
echo -e "  ${GREEN}Passed: $CHECKS_PASSED${NC}"
echo -e "  ${RED}Failed: $CHECKS_FAILED${NC}"
echo -e "  Total:  $TOTAL"
echo ""

if [ "$CHECKS_FAILED" -eq "0" ]; then
    echo -e "${GREEN}✓ All checks passed! Deployment is ready.${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠ Some checks failed. Review the output above.${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Review failed checks"
    echo "  2. Run relevant setup script:"
    echo "     - EBS CSI: bash scripts/setup-ebs-csi-iam.sh"
    echo "     - Security: bash scripts/configure-security-groups.sh"
    echo "     - Monitoring: bash scripts/setup-monitoring-logging.sh"
    echo "  3. Re-run this script to verify"
    exit 1
fi

