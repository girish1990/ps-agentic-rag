# EKS Fargate Solr - eksctl Deployment Guide

This guide explains how to deploy Solr on EKS using **eksctl** - the AWS CLI wrapper for EKS.

## Why eksctl?

**eksctl** is the easiest way to create and manage EKS clusters:
- ✅ Single YAML config file
- ✅ Automatic VPC, security groups, NAT setup
- ✅ Manages IAM roles automatically
- ✅ Add-on management built-in
- ✅ Simpler than CloudFormation or Terraform
- ✅ AWS CLI native

## Prerequisites

### Install Required Tools

```bash
# eksctl (AWS EKS management tool)
brew install weaveworks/tap/eksctl

# AWS CLI
brew install awscli

# kubectl
brew install kubectl

# Verify installations
eksctl version
aws --version
kubectl version --client
```

### AWS Credentials

Configure AWS credentials:
```bash
aws configure --profile default
# Or use existing profile
aws configure --profile my-profile
```

Verify access:
```bash
aws sts get-caller-identity
```

## Quick Start

### 1. Deploy EKS Cluster with Solr

```bash
cd eks-fargate-solr

# Make script executable
chmod +x scripts/deploy-eks-eksctl.sh

# Deploy (takes 15-25 minutes)
./scripts/deploy-eks-eksctl.sh eks-solr-cluster us-east-1 default
```

That's it! The script:
1. Creates VPC, subnets, security groups
2. Creates EKS cluster with Fargate
3. Installs EBS CSI Driver
4. Deploys Solr StatefulSet
5. Sets up LoadBalancer

### 2. Access Solr

```bash
# Get LoadBalancer endpoint
kubectl get svc solr-lb -n solr

# Open in browser
# http://<LOAD_BALANCER_DNS>:8983/solr
```

### 3. Clean Up

```bash
# Delete EKS cluster (removes ALL resources)
eksctl delete cluster --name eks-solr-cluster --region us-east-1
```

---

## Configuration

### Cluster Configuration File

The cluster configuration is in: `infra/eks-cluster-config.yaml`

```yaml
metadata:
  name: eks-solr-cluster
  region: us-east-1

vpc:
  cidr: 10.0.0.0/16
  nat:
    gateway: HighlyAvailable  # 1 NAT per AZ

fargateProfiles:
  - name: solr-profile
    selectors:
      - namespace: solr

addons:
  - aws-ebs-csi-driver
  - vpc-cni
  - kube-proxy
  - coredns
```

### Customizing the Cluster

Edit `infra/eks-cluster-config.yaml`:

**Change region:**
```yaml
metadata:
  region: us-west-2  # or any AWS region
```

**Change cluster name:**
```yaml
metadata:
  name: my-solr-cluster
```

**Add managed node group:**
```yaml
managedNodeGroups:
  - name: compute-nodes
    desiredCapacity: 2
    instanceType: t3.large
    spot: true  # Use cheaper spot instances
```

**Change VPC CIDR:**
```yaml
vpc:
  cidr: 172.16.0.0/16  # Your custom range
```

---

## Management Commands

### Create Cluster

```bash
# Using configuration file
eksctl create cluster -f infra/eks-cluster-config.yaml \
  --region us-east-1 \
  --profile default

# Or with inline parameters
eksctl create cluster \
  --name eks-solr \
  --region us-east-1 \
  --fargate
```

### List Clusters

```bash
# All clusters in region
eksctl get cluster --region us-east-1

# Get cluster details
eksctl describe cluster --name eks-solr-cluster --region us-east-1
```

### Manage Add-ons

```bash
# List installed add-ons
eksctl get addons --cluster eks-solr-cluster --region us-east-1

# Install add-on
eksctl create addon \
  --name aws-ebs-csi-driver \
  --cluster eks-solr-cluster \
  --region us-east-1

# Update add-on
eksctl update addon \
  --name aws-ebs-csi-driver \
  --cluster eks-solr-cluster \
  --region us-east-1 \
  --version 1.25.0

# Delete add-on
eksctl delete addon \
  --name aws-ebs-csi-driver \
  --cluster eks-solr-cluster \
  --region us-east-1
```

### Manage Fargate Profiles

```bash
# List Fargate profiles
eksctl get fargateprofile \
  --cluster eks-solr-cluster \
  --region us-east-1

# Create Fargate profile
eksctl create fargateprofile \
  --cluster eks-solr-cluster \
  --name production \
  --namespace prod \
  --region us-east-1

# Delete Fargate profile
eksctl delete fargateprofile \
  --cluster eks-solr-cluster \
  --name production \
  --region us-east-1
```

### Manage Node Groups

```bash
# List node groups
eksctl get nodegroup \
  --cluster eks-solr-cluster \
  --region us-east-1

# Create node group
eksctl create nodegroup \
  --cluster eks-solr-cluster \
  --name compute \
  --node-type t3.medium \
  --nodes 2 \
  --region us-east-1

# Scale node group
eksctl scale nodegroup \
  --cluster eks-solr-cluster \
  --name compute \
  --nodes 3 \
  --nodes-max 5 \
  --region us-east-1

# Delete node group
eksctl delete nodegroup \
  --cluster eks-solr-cluster \
  --name compute \
  --region us-east-1
```

### Delete Cluster

```bash
# Delete entire cluster (warning: removes all resources!)
eksctl delete cluster \
  --name eks-solr-cluster \
  --region us-east-1 \
  --wait

# Delete without waiting
eksctl delete cluster \
  --name eks-solr-cluster \
  --region us-east-1
```

---

## Advanced Configuration

### Multi-Region Setup

Create separate configuration files for each region:

`eks-cluster-config-us-west-2.yaml`:
```yaml
metadata:
  name: eks-solr-us-west-2
  region: us-west-2
  # ... rest of config
```

Deploy to multiple regions:
```bash
eksctl create cluster -f eks-cluster-config-us-west-2.yaml
```

### Spot Instance Migration

Update configuration to use spot instances:

```yaml
managedNodeGroups:
  - name: solr-nodes
    spot: true  # Enable spot pricing
    spotPrice: "0.50"  # Max price
    desiredCapacity: 2
```

Redeploy:
```bash
eksctl update nodegroup \
  --cluster eks-solr-cluster \
  --name solr-nodes \
  --region us-east-1 \
  --update-config maxUnavailable=1
```

### Custom Security Groups

```bash
# Get VPC ID
VPC_ID=$(eksctl describe cluster \
  --name eks-solr-cluster \
  --region us-east-1 | grep VPC | awk '{print $NF}')

# Create custom security group
aws ec2 create-security-group \
  --group-name solr-custom-sg \
  --description "Custom Solr SG" \
  --vpc-id $VPC_ID

# Add rules
aws ec2 authorize-security-group-ingress \
  --group-name solr-custom-sg \
  --protocol tcp \
  --port 8983 \
  --cidr 0.0.0.0/0
```

### OIDC Provider for IRSA

eksctl automatically creates OIDC provider for IAM Roles for Service Accounts (IRSA):

```bash
# List OIDC providers
eksctl utils describe-addon-versions \
  --region us-east-1 \
  --kubernetes-version 1.28 \
  --name aws-ebs-csi-driver
```

---

## Troubleshooting

### Cluster Creation Fails

```bash
# Check CloudFormation stack for details
aws cloudformation describe-stack-events \
  --stack-name eksctl-eks-solr-cluster-cluster \
  --region us-east-1

# View stack status
aws cloudformation describe-stacks \
  --stack-name eksctl-eks-solr-cluster-cluster \
  --region us-east-1
```

### Pods Not Starting on Fargate

```bash
# Check Fargate logs
kubectl describe pod <pod-name> -n solr

# Check Fargate profile
eksctl describe fargateprofile \
  --cluster eks-solr-cluster \
  --name solr-profile \
  --region us-east-1

# Verify namespace selector
kubectl get fargateprofile -o yaml
```

### EBS CSI Driver Issues

```bash
# Check driver pods
kubectl get pods -n kube-system | grep ebs

# View driver logs
kubectl logs -n kube-system -l app=ebs-csi-controller

# Check IAM role
eksctl describe addon \
  --name aws-ebs-csi-driver \
  --cluster eks-solr-cluster \
  --region us-east-1
```

### kubeconfig Issues

```bash
# Update kubeconfig manually
eksctl utils write-kubeconfig \
  --cluster eks-solr-cluster \
  --region us-east-1 \
  --set-kubeconfig-context

# Verify context
kubectl config current-context
kubectl config get-contexts
```

---

## Monitoring & Logging

### View Cluster Logs

```bash
# Control plane logs
eksctl utils logs \
  --cluster eks-solr-cluster \
  --region us-east-1 \
  --follow

# Or check CloudWatch
aws logs describe-log-groups --region us-east-1 | grep /aws/eks
```

### Monitor Resources

```bash
# Cluster status
eksctl describe cluster \
  --name eks-solr-cluster \
  --region us-east-1

# Node status
kubectl get nodes -o wide

# Pod status
kubectl get pods -n solr -o wide

# Resource usage
kubectl top pods -n solr
kubectl top nodes
```

---

## Cost Optimization

### Using Spot Instances

```yaml
managedNodeGroups:
  - name: solr-nodes
    spot: true
    spotPrice: "0.50"  # Adjust based on region
    desiredCapacity: 2
```

### Fargate vs Managed Nodes

**Fargate** (recommended for Solr):
- ✅ No node management
- ✅ Pay per pod
- ✅ Perfect for small/medium workloads
- ✅ Auto-scales

**Managed Nodes:**
- ✅ More control
- ✅ Better for large deployments
- ✅ Lower cost for sustained workloads

### Cost Estimation

```bash
# EKS Fargate monthly cost (approximate):
# - Solr pod: 0.5 vCPU * $0.04/hour * 730 hours = $14.60
# - Solr pod: 2 GB RAM * $0.004/hour * 730 hours = $5.84
# - EBS volume: 50GB * $0.10/month = $5.00
# - NAT gateway: $32/month (per AZ)
# Total: ~$90-120/month
```

---

## Deployment Patterns

### Pattern 1: Development

```bash
# Minimal config
eksctl create cluster \
  --name dev-solr \
  --region us-east-1 \
  --fargate \
  --version 1.28
```

### Pattern 2: Production

Use `infra/eks-cluster-config.yaml` with:
- ✅ Highly available NAT gateways
- ✅ Multiple add-ons
- ✅ Logging enabled
- ✅ EBS encryption

```bash
./scripts/deploy-eks-eksctl.sh prod-solr us-east-1 default
```

### Pattern 3: Multi-Region

Deploy same config to multiple regions:

```bash
for region in us-east-1 us-west-2 eu-west-1; do
  eksctl create cluster \
    -f infra/eks-cluster-config.yaml \
    --region $region
done
```

---

## eksctl vs CloudFormation vs Terraform

| Feature | eksctl | CloudFormation | Terraform |
|---------|--------|---|---|
| Ease of use | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐ |
| Learning curve | Low | Medium | Medium |
| Configuration | YAML | JSON/YAML | HCL |
| Flexibility | High | Very High | Very High |
| State management | AWS only | AWS only | Any backend |
| Best for | EKS | AWS multi-service | Multi-cloud |
| Community | Growing | Large | Very Large |

---

## Useful Resources

- [eksctl Documentation](https://eksctl.io/)
- [eksctl GitHub](https://github.com/weaveworks/eksctl)
- [EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [Fargate Documentation](https://docs.aws.amazon.com/eks/latest/userguide/fargate.html)

---

## Quick Reference

```bash
# Create cluster
eksctl create cluster -f infra/eks-cluster-config.yaml

# Deploy Solr
./scripts/deploy-eks-eksctl.sh

# Check status
eksctl get cluster

# View add-ons
eksctl get addons --cluster <name>

# View nodes
kubectl get nodes

# View pods
kubectl get pods -n solr

# View LoadBalancer
kubectl get svc -n solr

# Delete cluster
eksctl delete cluster --name <name>

# Get help
eksctl help
eksctl create cluster --help
```

---

**Last Updated**: February 2026
