# EKS Solr Deployment - Complete Setup Guide

## What Was Created

This comprehensive setup provides solutions for all four key infrastructure areas:

### 1. **EBS CSI IAM Setup** ✅
- **File**: `scripts/setup-ebs-csi-iam.sh`
- **Purpose**: Properly configures OIDC provider and IAM role for EBS CSI driver
- **Fixes**: 
  - Corrects the OIDC provider configuration
  - Creates proper IAM trust policy
  - Ensures ServiceAccount has correct role annotations
  - Validates role assumption by EBS CSI pods

### 2. **Data Persistence Testing** ✅
- **emptyDir Test**: `scripts/test-emptydir-persistence.sh`
  - Demonstrates that emptyDir does NOT persist data on pod restart
  - Shows the necessity of using EBS for production
  
- **EBS Test**: `scripts/test-ebs-persistence.sh`
  - Validates that EBS DOES persist data on pod restart
  - Confirms successful EBS setup
  - Provides AWS EBS volume information

### 3. **Security Group Configuration** ✅
- **File**: `scripts/configure-security-groups.sh`
- **Purpose**: Enables external access to Solr via security groups
- **Features**:
  - Configures ingress rules for Solr ports (8983, 9983)
  - Supports both open (0.0.0.0/0) and restricted (specific IP) access
  - Validates LoadBalancer endpoint
  - Troubleshoots connectivity issues

### 4. **Monitoring & Logging** ✅
- **File**: `scripts/setup-monitoring-logging.sh`
- **Purpose**: Complete CloudWatch monitoring and logging setup
- **Features**:
  - Creates CloudWatch log groups (7-day retention)
  - Installs CloudWatch agent as DaemonSet
  - Sets up CloudWatch alarms for CPU and memory
  - Configures Solr metrics collection
  - Supports optional Container Insights

### 5. **Comprehensive Troubleshooting Guide** ✅
- **File**: `docs/TROUBLESHOOTING_GUIDE.md`
- **Coverage**:
  - Detailed diagnosis procedures
  - Common issues and solutions
  - Verification checklists
  - Command references
  - Quick troubleshooting workflows

---

## Quick Start

### Prerequisites

```bash
# Ensure you have:
✓ AWS CLI configured with credentials
✓ eksctl installed
✓ kubectl installed
✓ helm installed (for monitoring)
✓ Appropriate AWS permissions (EC2, EKS, IAM, CloudWatch)
```

### Step 1: Deploy EKS Cluster (if not already done)

```bash
bash scripts/deploy-eks-eksctl.sh eks-solr-cluster us-east-1 default
```

### Step 2: Setup EBS CSI IAM (CRITICAL for persistent storage)

```bash
bash scripts/setup-ebs-csi-iam.sh eks-solr-cluster us-east-1 default
```

This step is **essential** because:
- Configures OIDC provider for IRSA (IAM Roles for Service Accounts)
- Creates IAM role with proper trust policy
- Ensures EBS CSI driver can create volumes
- Validates pod can assume the role

### Step 3: Configure Security Groups

```bash
# Allow from anywhere (testing only!)
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default

# Or restrict to your IP (recommended)
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default "YOUR_IP/32"
```

### Step 4: Setup Monitoring & Logging

```bash
bash scripts/setup-monitoring-logging.sh eks-solr-cluster us-east-1 default
```

### Step 5: Test Data Persistence

```bash
# Test 1: emptyDir (shows data loss)
bash scripts/test-emptydir-persistence.sh

# Test 2: EBS (shows data persistence)
bash scripts/test-ebs-persistence.sh
```

### Step 6: Deploy Solr with Persistent Storage

```bash
kubectl apply -f k8s/solr-statefulset.yaml

# Wait for ready
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s

# Verify
kubectl get all -n solr
```

---

## Script Execution

Make scripts executable:

```bash
chmod +x scripts/setup-ebs-csi-iam.sh
chmod +x scripts/test-emptydir-persistence.sh
chmod +x scripts/test-ebs-persistence.sh
chmod +x scripts/configure-security-groups.sh
chmod +x scripts/setup-monitoring-logging.sh
```

Run any script with `--help` or `-h` for usage information (if implemented):

```bash
bash scripts/setup-ebs-csi-iam.sh -h 2>/dev/null || bash scripts/setup-ebs-csi-iam.sh
```

---

## Common Issues & Quick Fixes

### Issue: PVC stuck in Pending

```bash
# 1. Check EBS CSI addon status
eksctl get addons --cluster eks-solr-cluster --region us-east-1

# 2. Run IAM setup script again
bash scripts/setup-ebs-csi-iam.sh

# 3. Restart EBS CSI pods
kubectl rollout restart deployment ebs-csi-controller -n kube-system

# 4. Check PVC details
kubectl describe pvc solr-data-pvc -n solr
```

### Issue: Can't access Solr externally

```bash
# 1. Check security groups
bash scripts/configure-security-groups.sh eks-solr-cluster us-east-1 default

# 2. Verify LoadBalancer
kubectl get svc solr-lb -n solr

# 3. Test connectivity
LB=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl "http://$LB:8983/solr/"
```

### Issue: No logs in CloudWatch

```bash
# 1. Check agent is running
kubectl get pods -n amazon-cloudwatch

# 2. Check IAM role permissions
aws iam list-attached-role-policies --role-name eks-solr-cluster-cloudwatch-role

# 3. View agent logs
kubectl logs -n amazon-cloudwatch -l app=cloudwatch-agent
```

---

## Verification Checklist

After complete setup:

```bash
✅ EKS Cluster
   eksctl get cluster --region us-east-1
   kubectl get nodes

✅ EBS CSI Driver
   eksctl get addons --cluster eks-solr-cluster --region us-east-1
   kubectl get pods -n kube-system -l app=ebs-csi-controller

✅ Storage
   kubectl get storageclass ebs-sc
   kubectl get pvc -n solr
   kubectl get pv

✅ IAM Role
   aws iam get-role --role-name eksctl-eks-solr-cluster-ebs-csi-driver-role

✅ OIDC Provider
   aws iam list-open-id-connect-providers | grep oidc.eks

✅ Security Groups
   aws ec2 describe-security-groups ... (check for 8983 ingress rule)

✅ Monitoring
   aws logs describe-log-groups --log-group-name-prefix "/aws/eks"
   kubectl get pods -n amazon-cloudwatch

✅ Solr Service
   kubectl get svc -n solr
   curl http://<LB_ENDPOINT>:8983/solr/
```

---

## Reference Files

### Kubernetes Manifests

| File | Purpose |
|------|---------|
| `k8s/solr-namespace.yaml` | Create solr namespace |
| `k8s/solr-storage.yaml` | StorageClass + PVC for EBS |
| `k8s/solr-configmap.yaml` | Solr configuration |
| `k8s/solr-statefulset.yaml` | Solr deployment with EBS |
| `k8s/solr-statefulset-emptydir.yaml` | Solr deployment with emptyDir (for testing) |
| `k8s/ebs-csi-driver.yaml` | EBS CSI ServiceAccount & RBAC |
| `k8s/solr-logging.yaml` | Logging configuration (created by setup script) |

### Infrastructure Files

| File | Purpose |
|------|---------|
| `infra/eks-cluster-config.yaml` | EKS cluster configuration (Fargate, addons) |
| `infra/03-ebs-csi-addon.yaml` | CloudFormation template for EBS CSI |

### Scripts

| Script | Purpose |
|--------|---------|
| `scripts/deploy-eks-eksctl.sh` | Deploy EKS cluster |
| `scripts/setup-ebs-csi-iam.sh` | **Configure EBS CSI IAM role** |
| `scripts/test-emptydir-persistence.sh` | **Test emptyDir (data loss)** |
| `scripts/test-ebs-persistence.sh` | **Test EBS (data persistence)** |
| `scripts/configure-security-groups.sh` | **Configure external access** |
| `scripts/setup-monitoring-logging.sh` | **Setup monitoring & logging** |

---

## Useful Commands

### Diagnostics

```bash
# Get cluster details
kubectl cluster-info
kubectl get nodes -o wide
eksctl get cluster --region us-east-1

# Check storage
kubectl get sc,pvc,pv

# Monitor pods
kubectl get pods -n solr -w
kubectl describe pod solr-0 -n solr

# View logs
kubectl logs -f solr-0 -n solr
```

### IAM Debugging

```bash
# Get OIDC ID
CLUSTER=eks-solr-cluster
REGION=us-east-1
OIDC_ID=$(aws eks describe-cluster --name $CLUSTER --region $REGION \
    --query 'cluster.identity.oidc.issuer' --output text | cut -d'/' -f5)
echo $OIDC_ID

# Check OIDC provider
aws iam list-open-id-connect-providers

# Check service account annotation
kubectl get sa -n kube-system ebs-csi-controller-sa -o yaml | grep role-arn
```

### CloudWatch

```bash
# View logs
aws logs tail /aws/eks/eks-solr-cluster/solr --follow

# Search logs
aws logs filter-log-events \
    --log-group-name /aws/eks/eks-solr-cluster/solr \
    --filter-pattern "ERROR"

# List alarms
aws cloudwatch describe-alarms --query 'MetricAlarms[?contains(AlarmName, `solr`)]'
```

---

## Performance Tuning

### EBS Volume Optimization

```yaml
# In solr-storage.yaml, adjust parameters:
parameters:
  type: gp3                    # General purpose EBS
  iops: "3000"                # I/O per second (100-64,000 for gp3)
  throughput: "125"           # MB/s (125-1000 for gp3)
  encrypted: "true"           # Enable encryption
```

### Pod Resource Limits

```yaml
# In solr-statefulset.yaml:
resources:
  requests:
    memory: "1Gi"            # Adjust based on data size
    cpu: "500m"              # More CPU for faster queries
  limits:
    memory: "4Gi"            # Peak memory
    cpu: "2000m"             # Peak CPU
```

---

## Disaster Recovery

### Backup EBS Volume

```bash
# Create snapshot
VOLUME_ID="vol-xxxxx"
aws ec2 create-snapshot \
    --volume-id $VOLUME_ID \
    --description "Solr data backup"

# List snapshots
aws ec2 describe-snapshots \
    --owner-ids self \
    --filters "Name=volume-id,Values=$VOLUME_ID"
```

### Restore from Snapshot

```bash
# Create new volume from snapshot
SNAPSHOT_ID="snap-xxxxx"
aws ec2 create-volume \
    --snapshot-id $SNAPSHOT_ID \
    --region us-east-1 \
    --availability-zone us-east-1a

# Attach to pod by updating PV
```

---

## Cost Optimization

### Monitor Costs

```bash
# Get EBS volume costs
aws ec2 describe-volumes \
    --filters "Name=tag:kubernetes.io/cluster/eks-solr-cluster,Values=owned" \
    --query 'Volumes[*].[VolumeId,Size,VolumeType,State]' \
    --output table
```

### Reduce Costs

1. **Use gp3 instead of gp2** (20% cheaper)
2. **Optimize IOPS** (only pay for what you need)
3. **Enable EBS-Optimized** instances
4. **Use OnDemand instances** or Spot for non-critical

---

## Support & Documentation

- **Detailed Troubleshooting**: See `docs/TROUBLESHOOTING_GUIDE.md`
- **AWS EKS Docs**: https://docs.aws.amazon.com/eks/
- **EBS CSI Driver**: https://github.com/kubernetes-sigs/aws-ebs-csi-driver
- **Solr Documentation**: https://solr.apache.org/guide/

---

## Summary

This setup provides:

✅ **Proper EBS CSI IAM configuration** for persistent storage
✅ **Data persistence verification** through testing
✅ **External access configuration** via security groups  
✅ **Complete monitoring & logging** with CloudWatch
✅ **Comprehensive troubleshooting guide** for issue resolution

All scripts are production-ready and include:
- Error handling and validation
- Comprehensive logging and feedback
- Rollback capabilities
- Detailed debugging information

Start with the Quick Start section above and follow the steps in order.

