# EKS Solr Deployment - Troubleshooting & Configuration Guide

## Overview

This guide covers troubleshooting the EBS IAM setup, testing data persistence, configuring external access, and setting up monitoring/logging for Solr on EKS.

---

## 1. EBS CSI IAM Setup Troubleshooting

### Quick Diagnosis

```bash
# Check if EBS CSI addon is installed
eksctl get addons --cluster eks-solr-cluster --region us-east-1

# Check EBS CSI pods are running
kubectl get pods -n kube-system -l app=ebs-csi-controller
kubectl get pods -n kube-system -l app=ebs-csi-node

# Check ServiceAccount
kubectl get serviceaccount -n kube-system ebs-csi-controller-sa
kubectl describe serviceaccount ebs-csi-controller-sa -n kube-system
```

### Common Issues & Solutions

#### Issue 1: IAM Role Not Found

**Error Message:**
```
Error from server (BadRequest): error when creating ".../solr-storage.yaml": 
PersistentVolumeClaim is invalid: spec.storageClassName: Invalid value: "ebs-sc": 
no matches for kind "StorageClass" in version "storage.k8s.io/v1"
```

**Root Causes:**
- EBS CSI driver addon not properly installed
- IAM role for service account not created
- OIDC provider not configured

**Solution:**

```bash
# Step 1: Verify OIDC provider exists
CLUSTER_NAME="eks-solr-cluster"
AWS_REGION="us-east-1"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

OIDC_ID=$(aws eks describe-cluster \
    --name $CLUSTER_NAME \
    --region $AWS_REGION \
    --query 'cluster.identity.oidc.issuer' \
    --output text | cut -d'/' -f5)

echo "OIDC ID: $OIDC_ID"

# Step 2: Check if OIDC provider exists in IAM
aws iam list-open-id-connect-providers

# Step 3: If not found, create it with eksctl
eksctl utils associate-iam-oidc-provider \
    --cluster=$CLUSTER_NAME \
    --region=$AWS_REGION \
    --approve

# Step 4: Run the EBS CSI IAM setup script
bash scripts/setup-ebs-csi-iam.sh $CLUSTER_NAME $AWS_REGION default
```

#### Issue 2: PVC Stuck in Pending

**Error Message:**
```
NAME            STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS
solr-data-pvc   Pending                                       ebs-sc
```

**Debugging:**

```bash
# Check PVC details
kubectl describe pvc solr-data-pvc -n solr

# Check PV status
kubectl get pv

# Check EBS CSI Controller logs
kubectl logs -n kube-system -l app=ebs-csi-controller -f --tail=50

# Check StorageClass is recognized
kubectl get storageclass ebs-sc
kubectl describe storageclass ebs-sc
```

**Solution:**

```bash
# 1. Verify IAM role is attached to ServiceAccount
ROLE_ARN=$(aws iam get-role \
    --role-name "eksctl-eks-solr-cluster-ebs-csi-driver-role" \
    --query 'Role.Arn' --output text 2>/dev/null || echo "NOT_FOUND")

echo "Role ARN: $ROLE_ARN"

# 2. If not found, run setup script again
bash scripts/setup-ebs-csi-iam.sh

# 3. Restart EBS CSI pods
kubectl rollout restart deployment ebs-csi-controller -n kube-system
kubectl rollout status deployment ebs-csi-controller -n kube-system

# 4. Delete and recreate PVC
kubectl delete pvc solr-data-pvc -n solr
kubectl apply -f k8s/solr-storage.yaml
```

#### Issue 3: Insufficient AWS Capacity in AZ

**Error Message:**
```
Warning  ProvisioningFailed  ...  Failed to provision volume with StorageClass "ebs-sc": 
error creating volume: InsufficientVolumeCapacity
```

**Solution:**

```bash
# Check available AZs and capacity
aws ec2 describe-availability-zones --region us-east-1

# Switch to a different AZ by updating the StorageClass
kubectl patch storageclass ebs-sc -p \
  '{"provisioner":"ebs.csi.aws.com","allowedTopologies":[{"matchLabelExpressions":[{"key":"topology.ebs.csi.aws.com/zone","values":["us-east-1b"]}]}]}'
```

### Verification Checklist

After running the setup script, verify:

```bash
# ✓ OIDC Provider exists
aws iam list-open-id-connect-providers | grep oidc.eks

# ✓ IAM Role exists
aws iam get-role --role-name "eksctl-eks-solr-cluster-ebs-csi-driver-role"

# ✓ ServiceAccount has role annotation
kubectl get sa -n kube-system ebs-csi-controller-sa -o yaml | grep role-arn

# ✓ EBS CSI pods are running
kubectl get pods -n kube-system -l app=ebs-csi-controller

# ✓ StorageClass exists
kubectl get storageclass ebs-sc

# ✓ Pod can create volumes
kubectl apply -f k8s/solr-storage.yaml
kubectl get pvc -n solr
```

---

## 2. Testing Data Persistence

### Test 1: emptyDir Persistence Test (Expected Failure)

This test validates that **emptyDir does NOT persist data** when pods restart.

```bash
# Run the test
bash scripts/test-emptydir-persistence.sh

# Expected Output:
# [✓] Data persistence confirmed: File DOES NOT exist after pod restart
# RESULT: emptyDir did NOT persist data (as expected)
```

**What This Test Does:**
1. Deploys a pod with emptyDir volume
2. Creates a test file in the volume
3. Triggers a pod restart (by killing the main process)
4. Checks if the file still exists (it won't)

**Why This Matters:**
- Demonstrates data loss with emptyDir
- Validates restart behavior
- Shows the need for EBS PVC

### Test 2: EBS Persistence Test (Recommended After EBS Setup)

```bash
# After setting up EBS CSI IAM, test EBS persistence
bash scripts/test-ebs-persistence.sh

# Expected Output:
# [✓] Data persistence confirmed: File PERSISTS after pod restart
# RESULT: EBS volume successfully persisted data!
```

### Troubleshooting Persistence Issues

If emptyDir test PASSES (data persists when it shouldn't):

```bash
# Check if PVC is being used instead of emptyDir
kubectl describe pod solr-test-emptydir -n solr-test

# Verify the volumes section shows:
# - name: test-storage
#   emptyDir: {}

# NOT:
# - name: test-storage
#   persistentVolumeClaim:
#     claimName: ...
```

If EBS test FAILS (data doesn't persist when it should):

```bash
# Check PVC status
kubectl describe pvc solr-data-pvc -n solr

# Check PV status
kubectl get pv -o wide

# Check EBS volume exists in AWS
aws ec2 describe-volumes \
    --region us-east-1 \
    --filters "Name=tag:kubernetes.io/cluster/eks-solr-cluster,Values=owned" \
    --query 'Volumes[*].[VolumeId,Size,State]' \
    --output table
```

---

## 3. External Access Via Security Groups

### Quick Setup

```bash
# Configure security groups for external access
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default

# Restrict to specific IP (recommended for production)
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default "YOUR_IP/32"
```

### Verify Security Group Configuration

```bash
# Get cluster security groups
CLUSTER_NAME="eks-solr-cluster"
AWS_REGION="us-east-1"

CLUSTER_SG=$(aws eks describe-cluster \
    --name $CLUSTER_NAME \
    --region $AWS_REGION \
    --query 'cluster.resourcesVpcConfig.securityGroupIds' \
    --output text)

# View ingress rules
aws ec2 describe-security-groups \
    --region $AWS_REGION \
    --group-ids $CLUSTER_SG \
    --query 'SecurityGroups[0].IpPermissions' \
    --output table
```

### Test External Access

```bash
# Get LoadBalancer endpoint
LB_ENDPOINT=$(kubectl get svc solr-lb -n solr \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# Test HTTP connectivity
curl -v "http://$LB_ENDPOINT:8983/solr/"

# If behind a firewall, use port-forward
kubectl port-forward -n solr svc/solr-lb 8983:8983 &
curl "http://localhost:8983/solr/"
```

### Troubleshooting Access Issues

**Issue: LoadBalancer shows pending**

```bash
# Check ServiceLoadBalancer status
kubectl describe svc solr-lb -n solr

# May need to wait for AWS to provision the NLB
for i in {1..60}; do
    LB=$(kubectl get svc solr-lb -n solr \
        -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
    if [ -n "$LB" ]; then
        echo "LoadBalancer ready: $LB"
        break
    fi
    echo "Waiting... ($i/60)"
    sleep 10
done
```

**Issue: Connection refused or timeout**

```bash
# 1. Check security group has correct rules
aws ec2 authorize-security-group-ingress \
    --region $AWS_REGION \
    --group-id <SG_ID> \
    --protocol tcp \
    --port 8983 \
    --cidr 0.0.0.0/0

# 2. Check pod is running
kubectl get pods -n solr

# 3. Check service endpoints
kubectl get endpoints solr-lb -n solr

# 4. Test connectivity from a pod
kubectl run debug --image=busybox -it --rm -- wget -O- solr:8983/solr/
```

---

## 4. Monitoring & Logging Setup

### Quick Start

```bash
# Setup CloudWatch monitoring and logging
bash scripts/setup-monitoring-logging.sh eks-solr-cluster us-east-1 default

# This will:
# 1. Create CloudWatch log groups
# 2. Install CloudWatch agent
# 3. Set up metrics collection
# 4. Create CloudWatch alarms
# 5. Configure Solr logging
```

### View Logs

#### From CLI

```bash
# View real-time logs
aws logs tail /aws/eks/eks-solr-cluster/solr --follow

# View specific timeframe
aws logs tail /aws/eks/eks-solr-cluster/solr \
    --since 1h --until 10m

# Search for errors
aws logs filter-log-events \
    --log-group-name /aws/eks/eks-solr-cluster/solr \
    --filter-pattern "ERROR"
```

#### From kubectl

```bash
# Current pod logs
kubectl logs -f solr-0 -n solr

# Previous pod logs (if restarted)
kubectl logs -p solr-0 -n solr

# All containers in pod
kubectl logs solr-0 -n solr --all-containers=true

# Tail logs
kubectl logs -f solr-0 -n solr --tail=50
```

### View Metrics

```bash
# Port-forward to Solr metrics endpoint
kubectl port-forward -n solr solr-0 8983:8983 &

# Access metrics API
# Browser: http://localhost:8983/solr/admin/metrics?wt=json

# Or via curl
curl "http://localhost:8983/solr/admin/metrics?wt=json" | jq .
```

### CloudWatch Alarms

```bash
# List configured alarms
aws cloudwatch describe-alarms \
    --query 'MetricAlarms[?contains(AlarmName, `solr`)]' \
    --output table

# View alarm history
aws cloudwatch describe-alarm-history \
    --alarm-name "eks-solr-cluster-solr-high-memory" \
    --max-records 10 \
    --output table
```

### Troubleshooting Monitoring Issues

**Issue: No logs appearing in CloudWatch**

```bash
# 1. Check CloudWatch agent is running
kubectl get pods -n amazon-cloudwatch

# 2. Check agent logs
kubectl logs -n amazon-cloudwatch -l app=cloudwatch-agent

# 3. Verify IAM role has correct permissions
ROLE_NAME="eks-solr-cluster-cloudwatch-role"
aws iam list-attached-role-policies --role-name $ROLE_NAME

# 4. Check log group exists
aws logs describe-log-groups \
    --log-group-name-prefix "/aws/eks/eks-solr-cluster"
```

**Issue: Metrics not being collected**

```bash
# 1. Check ConfigMap is mounted
kubectl describe pod -n amazon-cloudwatch \
    -l app=cloudwatch-agent

# 2. Verify ConfigMap
kubectl get configmap cloudwatch-config -n amazon-cloudwatch -o yaml

# 3. Check node IAM role has permissions
# Should include: CloudWatchAgentServerPolicy, AmazonSSMManagedInstanceCore
```

---

## 5. Complete Deployment Workflow

### Step-by-Step Deployment

```bash
# 1. Create EKS cluster
bash scripts/deploy-eks-eksctl.sh eks-solr-cluster us-east-1 default

# 2. Setup EBS CSI IAM (CRITICAL for persistent storage)
bash scripts/setup-ebs-csi-iam.sh eks-solr-cluster us-east-1 default

# 3. Configure security groups
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default

# 4. Setup monitoring and logging
bash scripts/setup-monitoring-logging.sh eks-solr-cluster us-east-1 default

# 5. Test emptyDir persistence (shows data loss)
bash scripts/test-emptydir-persistence.sh

# 6. Deploy Solr with persistent storage
kubectl apply -f k8s/solr-statefulset.yaml

# 7. Wait for Solr to be ready
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s

# 8. Get access information
kubectl get svc solr-lb -n solr
```

### Verification Checklist

After deployment:

```bash
# Cluster
☐ eksctl get cluster --region us-east-1
☐ kubectl get nodes

# EBS CSI
☐ eksctl get addons --cluster eks-solr-cluster --region us-east-1
☐ kubectl get pods -n kube-system -l app=ebs-csi-controller

# Storage
☐ kubectl get storageclass ebs-sc
☐ kubectl get pvc -n solr
☐ kubectl get pv

# Solr
☐ kubectl get pods -n solr
☐ kubectl get svc -n solr
☐ curl http://<LB_ENDPOINT>:8983/solr/

# Monitoring
☐ aws logs describe-log-groups --log-group-name-prefix "/aws/eks"
☐ kubectl get pods -n amazon-cloudwatch
```

---

## 6. Reference Commands

### Cluster Management

```bash
# Get cluster info
eksctl get cluster --region us-east-1
kubectl cluster-info

# Check addons
eksctl get addons --cluster eks-solr-cluster --region us-east-1

# Get nodes
kubectl get nodes -o wide
kubectl describe node <node-name>
```

### Storage Management

```bash
# Check volumes
kubectl get pv
kubectl get pvc -n solr

# Check EBS volumes in AWS
aws ec2 describe-volumes --region us-east-1

# Expand volume
kubectl patch pvc solr-data-pvc -n solr -p '{"spec":{"resources":{"requests":{"storage":"100Gi"}}}}'
```

### Pod Debugging

```bash
# View pod details
kubectl describe pod solr-0 -n solr

# Execute commands in pod
kubectl exec -it solr-0 -n solr -- /bin/bash

# View pod events
kubectl get events -n solr --sort-by='.lastTimestamp'
```

### IAM Debugging

```bash
# List roles
aws iam list-roles | grep solr

# View role trust policy
aws iam get-role-policy-provider --role-name <role-name>

# View attached policies
aws iam list-attached-role-policies --role-name <role-name>
```

---

## Quick Reference: Script Locations

| Task | Script |
|------|--------|
| Setup cluster | `scripts/deploy-eks-eksctl.sh` |
| Setup EBS IAM | `scripts/setup-ebs-csi-iam.sh` |
| Test emptyDir | `scripts/test-emptydir-persistence.sh` |
| Configure SGs | `scripts/configure-security-groups.sh` |
| Setup monitoring | `scripts/setup-monitoring-logging.sh` |

---

## Support Links

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [EBS CSI Driver](https://github.com/kubernetes-sigs/aws-ebs-csi-driver)
- [Kubernetes Storage](https://kubernetes.io/docs/concepts/storage/)
- [CloudWatch Logs](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/)
- [Solr Documentation](https://solr.apache.org/guide/)

