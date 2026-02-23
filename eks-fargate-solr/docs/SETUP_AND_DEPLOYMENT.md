# EKS Fargate Solr - Complete Setup Guide

This project contains production-ready infrastructure and deployment configurations for running Apache Solr on AWS EKS Fargate with persistent storage using AWS EBS.

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Prerequisites](#prerequisites)
4. [Quick Start](#quick-start)
5. [Local Testing](#local-testing)
6. [EKS Deployment](#eks-deployment)
7. [Testing & Validation](#testing--validation)
8. [Production Considerations](#production-considerations)
9. [Troubleshooting](#troubleshooting)

## Overview

This project provides:

- **Stateful Solr deployment** on EKS Fargate
- **Persistent storage** using AWS EBS with automatic failover
- **High availability** with multiple availability zones
- **Production-ready networking** with VPC, Security Groups, and NLB
- **Local testing** capability with Podman and Docker Compose
- **Infrastructure as Code** using CloudFormation
- **Automated deployment scripts** for both local and EKS

### Key Features

✅ StatefulSet with persistent EBS volumes
✅ No data loss on pod recycle
✅ M1 Mac compatible (Podman/Docker)
✅ Production-grade networking
✅ Security best practices implemented
✅ Cost-optimized with Fargate
✅ Full IaC approach using CloudFormation

## Architecture

### Local Development (Podman)

```
┌─────────────────────────────────────┐
│     Podman Container Runtime        │
├─────────────────────────────────────┤
│  Solr Container (Port 8983)         │
│  ├── /var/solr/data (Volume Mount)  │
│  └── Health Checks                  │
├─────────────────────────────────────┤
│  Persistent Volume (Local Bind)     │
│  └── ${PROJECT}/data/solr           │
└─────────────────────────────────────┘
```

### EKS Fargate Production

```
┌──────────────────────────────────────────────┐
│           AWS Region                         │
├──────────────────────────────────────────────┤
│  VPC (10.0.0.0/16)                          │
│  ├─ Public Subnets (NAT Gateways)            │
│  └─ Private Subnets (Fargate Tasks)          │
├──────────────────────────────────────────────┤
│  EKS Cluster (1.28)                         │
│  └─ Fargate Profile                         │
│     └─ Solr Pod (StatefulSet)               │
│        ├── EBS Volume (50Gi - gp3)          │
│        ├── Health Checks                    │
│        └── Resource Limits                  │
├──────────────────────────────────────────────┤
│  Network Load Balancer (NLB)                │
│  └─ Port 8983 → Solr Service               │
├──────────────────────────────────────────────┤
│  Security Groups                            │
│  ├─ Cluster SG                              │
│  ├─ Node SG (Port 8983 from VPC)           │
│  └─ LB SG (Port 8983 from Internet)        │
└──────────────────────────────────────────────┘
```

## Prerequisites

### For All Methods

- AWS Account with appropriate permissions
- AWS CLI v2 configured with credentials
- kubectl installed and configured

### For Local Testing (M1 Mac)

- Podman installed (`brew install podman`)
- Docker Compose or podman-compose
- curl for testing APIs

### For EKS Deployment

- AWS credentials configured (`aws configure`)
- Permissions to create VPCs, EKS clusters, and EBS volumes
- Sufficient AWS account quotas

## Quick Start

### Option 1: Local Testing First (Recommended)

Start with local testing on your M1 Mac using Podman, then deploy to EKS.

#### Step 1: Local Podman Testing

```bash
# Navigate to the project
cd eks-fargate-solr

# Make scripts executable
chmod +x scripts/*.sh

# Deploy Solr locally with Podman
./scripts/deploy-local-podman.sh
```

Access Solr at: `http://localhost:8983/solr`

#### Step 2: Test Local Deployment

```bash
# Create a test collection
curl -X GET 'http://localhost:8983/solr/admin/collections?action=CREATE&name=testcol&numShards=1&replicationFactor=1'

# Insert test data
curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/testcol/update?commit=true' \
  -d '{
    "add": {
      "doc": {
        "id": "1",
        "title": "Test Document",
        "content": "This is a test"
      }
    }
  }'

# Query the data
curl 'http://localhost:8983/solr/testcol/select?q=*:*'
```

#### Step 3: Verify Data Persistence

```bash
# Stop the container
cd local && podman-compose down

# Restart the container
podman-compose up -d

# Query the data (should still be there)
curl 'http://localhost:8983/solr/testcol/select?q=*:*'
```

### Option 2: Direct EKS Deployment (eksctl)

Deploy directly to EKS Fargate using eksctl.

```bash
# Deploy to EKS with eksctl
./scripts/deploy-eks-eksctl.sh [project-name] [aws-region] [aws-profile]

# Example:
./scripts/deploy-eks-eksctl.sh eks-solr us-east-1 default
```

## Local Testing

### Local Podman Deployment Details

The local deployment uses podman-compose to provide full Kubernetes-like experience.

#### Architecture

```
docker-compose.yaml
├── Solr Service
│   ├── Image: solr:9.4
│   ├── Port: 8983
│   ├── Memory: 1.5-2GB (tuned for M1)
│   ├── Volume: solr-data (50GB capacity)
│   └── Healthcheck: HTTP ping every 30s
└── Local Storage
    └── data/solr (persistent data directory)
```

#### Useful Commands

```bash
# View logs
cd local && podman-compose logs -f

# Check container status
podman-compose ps

# Execute commands in container
podman exec solr-local solr version

# Stop Solr
podman-compose stop

# Start Solr
podman-compose start

# Remove everything (keep data by default)
podman-compose down

# Clean all data
rm -rf local/data/solr
```

#### M1 Mac Optimization

The docker-compose.yaml is optimized for M1 Macs with:

- Resource limits: 1.5 CPUs, 2GB RAM
- Resource requests: 1 CPU, 1.5GB RAM
- Local volume mount (fast)
- Health checks configured
- Proper networking for M1 compatibility

## EKS Deployment

### Infrastructure Setup

The CloudFormation templates deploy a complete production-ready infrastructure:

#### 1. VPC Stack (`01-vpc.yaml`)

Creates:
- VPC with 10.0.0.0/16 CIDR
- 2 Public Subnets for NAT Gateways
- 2 Private Subnets for Fargate tasks
- NAT Gateways for outbound access
- Internet Gateway
- Route tables with proper routing
- Security Groups (Cluster, Node, LoadBalancer)

Deployment:
```bash
aws cloudformation deploy \
  --template-file infra/01-vpc.yaml \
  --stack-name eks-solr-vpc \
  --parameter-overrides ProjectName=eks-solr \
  --region us-east-1 \
  --profile default \
  --capabilities CAPABILITY_IAM
```

#### 2. EKS Cluster Stack (`02-eks-cluster.yaml`)

Creates:
- EKS Cluster (Kubernetes 1.28)
- Fargate Profile for Solr namespace
- IAM roles for cluster and Fargate
- Logging enabled (API, audit, etc.)
- OIDC Provider for IRSA

Deployment:
```bash
aws cloudformation deploy \
  --template-file infra/02-eks-cluster.yaml \
  --stack-name eks-solr-cluster \
  --parameter-overrides ProjectName=eks-solr \
  --region us-east-1 \
  --profile default \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM
```

#### 3. EBS CSI Add-on Stack (`03-ebs-csi-addon.yaml`)

Installs:
- EBS CSI Driver (v1.24.0)
- IAM role for CSI driver with IRSA
- Enables persistent storage via EBS

Deployment:
```bash
aws cloudformation deploy \
  --template-file infra/03-ebs-csi-addon.yaml \
  --stack-name eks-solr-ebs-csi \
  --parameter-overrides ProjectName=eks-solr \
  --region us-east-1 \
  --profile default \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM
```

### Kubernetes Manifests

#### Storage Configuration (`k8s/solr-storage.yaml`)

```yaml
StorageClass: ebs-sc
├── Provisioner: ebs.csi.aws.com
├── Type: gp3 (General Purpose v3)
├── IOPS: 3000
├── Throughput: 125 MB/s
├── Encryption: Enabled
└── Reclaim Policy: Retain (keep data after PVC deletion)

PersistentVolumeClaim: solr-data-pvc
└── Size: 50Gi
    Access: ReadWriteOnce
```

#### StatefulSet Configuration (`k8s/solr-statefulset.yaml`)

```yaml
StatefulSet: solr
├── Replicas: 1
├── Image: solr:9.4
├── Port: 8983
├── Resources:
│   ├── Requests: 512Mi RAM, 250m CPU
│   └── Limits: 2Gi RAM, 1000m CPU
├── Health Checks:
│   ├── Liveness: /solr/admin/ping (30s interval)
│   └── Readiness: /solr/admin/ping (5s interval)
├── Volume Mount: /var/solr → PVC
└── Security Context: Non-root, read-only root

Services:
├── solr (Headless Service) - for StatefulSet
└── solr-lb (LoadBalancer Service) - external access
```

### Automated Deployment (eksctl)

Use the provided script for complete automated deployment with eksctl:

```bash
./scripts/deploy-eks-eksctl.sh [project-name] [region] [profile]

# Example:
./scripts/deploy-eks-eksctl.sh eks-solr us-east-1 default
```

The script does:
1. ✅ Validates eksctl and AWS CLI
2. ✅ Validates AWS credentials
3. ✅ Creates EKS cluster with eksctl (15-20 min)
4. ✅ Configures VPC, NAT, Security Groups (automatic)
5. ✅ Updates kubeconfig
6. ✅ Verifies and installs EBS CSI Driver
7. ✅ Deploys Solr StatefulSet with EBS storage
8. ✅ Waits for pod readiness (5-10 min)
9. ✅ Retrieves LoadBalancer endpoint

**Total deployment time: ~30-40 minutes**

## Testing & Validation

### 1. Verify Cluster & Networking

```bash
# Check cluster status
kubectl cluster-info

# List nodes (Fargate)
kubectl get nodes

# Check VPC and subnets
aws ec2 describe-vpcs --filters Name=tag:Project,Values=eks-solr
aws ec2 describe-subnets --filters Name=vpc-id,Values=vpc-xxxxx

# Check Security Groups
aws ec2 describe-security-groups --filters Name=tag:Project,Values=eks-solr
```

### 2. Verify EBS Storage

```bash
# Check StorageClass
kubectl get storageclass

# Check PVC
kubectl get pvc -n solr

# Check PV
kubectl get pv

# Describe PVC details
kubectl describe pvc solr-data-pvc -n solr
```

### 3. Verify Solr Deployment

```bash
# Check pod status
kubectl get pods -n solr

# Describe pod
kubectl describe pod solr-0 -n solr

# Check pod events
kubectl get events -n solr

# View logs
kubectl logs solr-0 -n solr

# Port forward for local testing
kubectl port-forward solr-0 8983:8983 -n solr &
curl http://localhost:8983/solr
```

### 4. Create and Test Collections

```bash
# Via LoadBalancer (external)
LB_IP=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# Create collection
curl -X GET "http://$LB_IP:8983/solr/admin/collections?action=CREATE&name=products&numShards=1&replicationFactor=1"

# Add document
curl -X POST -H 'Content-Type: application/json' \
  "http://$LB_IP:8983/solr/products/update?commit=true" \
  -d '{
    "add": {
      "doc": {
        "id": "prod-001",
        "name": "Testing Solr on EKS",
        "price": 99.99
      }
    }
  }'

# Query
curl -X GET "http://$LB_IP:8983/solr/products/select?q=*:*"
```

### 5. Test Data Persistence

```bash
# Get current pod name
POD_NAME=$(kubectl get pods -n solr -o jsonpath='{.items[0].metadata.name}')

# Delete pod (Kubernetes will create a new one)
kubectl delete pod solr-0 -n solr

# Wait for new pod to be ready
kubectl wait --for=condition=ready pod solr-0 -n solr --timeout=300s

# Query data (should still exist)
curl -X GET "http://$LB_IP:8983/solr/products/select?q=*:*"
```

### 6. Test Network Access

```bash
# Test from different pods in cluster
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n solr -- sh

# Inside pod shell:
curl http://solr:8983/solr/
curl http://solr-lb:8983/solr/
```

### 7. Check Security Groups

```bash
# Verify inbound rules
aws ec2 describe-security-groups \
  --group-ids sg-xxxxx \
  --query 'SecurityGroups[0].IpPermissions'

# Test NLB connectivity
nc -zv <nlb-endpoint> 8983
```

## Production Considerations

### 1. High Availability

For production, consider:

```yaml
# Update solr-statefulset.yaml replicas
replicas: 3

# Add pod anti-affinity
affinity:
  podAntiAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
    - weight: 100
      preference:
        matchExpressions:
        - key: kubernetes.io/hostname
          operator: NotIn
          values:
          - <node-name>
```

### 2. Storage Optimization

Current configuration:
- **Storage**: 50Gi gp3 volume
- **IOPS**: 3000
- **Throughput**: 125 MB/s
- **Reclaim Policy**: Retain

Production recommendations:
- Adjust size based on data growth
- Monitor IOPS utilization
- Consider io1 for consistent performance
- Set up automated backups

### 3. Performance Tuning

For Solr:
```yaml
# Adjust JVM memory based on workload
SOLR_JAVA_MEM: "-Xms2g -Xmx4g"

# Current settings:
# Requests: 512Mi RAM, 250m CPU
# Limits: 2Gi RAM, 1000m CPU
```

### 4. Monitoring & Logging

Set up:
- CloudWatch Logs for EKS control plane
- Container Insights for pod metrics
- Custom Solr metrics export
- Alarms for disk usage

### 5. Security

Implemented:
- ✅ VPC isolation
- ✅ Security Groups per layer
- ✅ Non-root container user
- ✅ Read-only root filesystem
- ✅ EBS encryption enabled
- ✅ Network policies recommended

Additional for production:
- [ ] Enable pod security policies
- [ ] Implement RBAC policies
- [ ] Add Calico network policies
- [ ] Enable audit logging
- [ ] Implement secrets management

### 6. Backup Strategy

```bash
# Manual snapshot of EBS volume
aws ec2 create-snapshot --volume-id vol-xxxxx

# Set up automated snapshots
aws dlm create-lifecycle-policy --execution-role-arn arn:aws:iam::account:role/ebs-dlm-role ...
```

### 7. Cost Optimization

Current costs (approximate):
- EKS Cluster: ~$0.10/hour
- Fargate vCPU: ~$0.04/hour per vCPU
- Fargate Memory: ~$0.004/hour per GB
- EBS gp3: ~$0.10/month per GB
- Data Transfer: varies

To optimize:
- Use Fargate spot for non-production
- Right-size resource requests
- Archive old data
- Use S3 for backups

## Troubleshooting

### Pod won't start

```bash
# Check pod events
kubectl describe pod solr-0 -n solr

# Check pod logs
kubectl logs solr-0 -n solr --tail=100

# Common issues:
# - PVC not bound: Check StorageClass and EBS CSI driver
# - Insufficient memory: Check Fargate profile and node resources
# - Image pull error: Check image availability and ECR permissions
```

### Storage issues

```bash
# PVC stuck in pending
kubectl describe pvc solr-data-pvc -n solr

# Check StorageClass
kubectl get storageclass
kubectl describe sc ebs-sc

# Check EBS CSI driver
kubectl get pods -n kube-system | grep ebs
kubectl logs -n kube-system -l app=ebs-csi-controller
```

### Network issues

```bash
# Test DNS
kubectl exec solr-0 -n solr -- nslookup solr
kubectl exec solr-0 -n solr -- nslookup kubernetes.default

# Test connectivity
kubectl exec -it debug -n solr -- bash
curl http://solr:8983/solr/

# Check security groups
aws ec2 describe-security-groups --group-ids sg-xxxxx
```

### LoadBalancer issues

```bash
# Check service
kubectl describe svc solr-lb -n solr

# Check NLB
aws elbv2 describe-load-balancers

# Check target groups
aws elbv2 describe-target-groups
```

### Scaling issues

```bash
# Check Fargate capacity
kubectl describe nodes

# Check resource quotas
kubectl describe resourcequota -n solr

# Check limits
kubectl describe limitrange -n solr
```

## Files Reference

```
eks-fargate-solr/
├── k8s/                          # Kubernetes manifests
│   ├── solr-namespace.yaml       # Namespace definition
│   ├── solr-storage.yaml         # StorageClass and PVC
│   ├── solr-statefulset.yaml     # StatefulSet and Services
│   ├── solr-configmap.yaml       # Configuration
│   └── ebs-csi-driver.yaml       # CSI driver RBAC
│
├── infra/                        # CloudFormation templates
│   └── eks-cluster-config.yaml  # eksctl cluster configuration
│
├── local/                        # Local Podman deployment
│   ├── docker-compose.yaml       # Compose configuration
│   ├── Dockerfile               # Solr image
│   ├── health-check.sh          # Health check script
│   └── solr.xml                 # Solr configuration
│
├── scripts/                      # Deployment scripts
│   ├── deploy-local-podman.sh   # Local Podman deployment
│   ├── deploy-local-k8s.sh      # Local KIND deployment
│   ├── deploy-eks-eksctl.sh     # EKS deployment (eksctl)
│   └── test-solr.sh             # Testing utilities
│
├── docs/                         # Documentation
│   ├── ARCHITECTURE.md          # Detailed architecture
│   ├── NETWORKING.md            # Network configuration
│   ├── EKSCTL_GUIDE.md          # eksctl reference guide
│   └── TROUBLESHOOTING.md       # Troubleshooting guide
│
└── README.md                     # This file
```

## Additional Resources

- [Apache Solr Documentation](https://solr.apache.org/guide/)
- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [AWS EBS CSI Driver](https://github.com/kubernetes-sigs/aws-ebs-csi-driver)
- [Kubernetes StatefulSets](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/)

## Support & Contribution

For issues or improvements, please refer to the troubleshooting section or create an issue in the repository.

---

**Last Updated**: February 2026
**Solr Version**: 9.4
**EKS Version**: 1.28
**Kubernetes**: Fargate
