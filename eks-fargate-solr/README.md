# EKS Fargate Solr - Apache Solr on AWS EKS with Persistent EBS Storage

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Status](https://img.shields.io/badge/status-production--ready-green)
![Solr](https://img.shields.io/badge/solr-9.4-orange)
![EKS](https://img.shields.io/badge/eks-1.28-blue)

Complete, production-ready deployment of Apache Solr on AWS EKS Fargate with persistent state management using AWS EBS.

## Key Features

- 🚀 **Stateful Solr Deployment**: StatefulSet with persistent EBS volumes
- 💾 **Zero Data Loss**: Automatic data persistence with EBS volumes
- 🏗️ **Production-Ready**: Complete VPC, security groups, and networking setup
- ⚡ **M1 Mac Compatible**: Full local testing with Podman on macOS
- 🔧 **Infrastructure as Code**: eksctl-based cluster management
- 🛡️ **Security First**: Non-root containers, encryption, security groups
- 📊 **High Availability**: Multi-AZ setup with Fargate
- 🔄 **Automatic Failover**: Pod restart with data preservation
- 📝 **Comprehensive**: Full documentation and deployment scripts
- ⚙️ **Simple Setup**: eksctl handles all AWS infrastructure automatically

## Quick Start (Choose One)

### Option 1: Local Testing First (Recommended for M1 Mac)

```bash
# Clone/navigate to project
cd eks-fargate-solr

# Make scripts executable
chmod +x scripts/*.sh

# 1. Deploy Solr locally with Podman
./scripts/deploy-local-podman.sh

# 2. Access Solr UI
open http://localhost:8983/solr

# 3. Test collection creation
curl -X GET 'http://localhost:8983/solr/admin/collections?action=CREATE&name=testcol&numShards=1&replicationFactor=1'

# 4. Test data persistence (see documentation)

# When ready, move to EKS → see Option 2
```

### Option 2: Deploy Directly to EKS (eksctl)

Deploy directly to EKS Fargate using **eksctl** (recommended - simple & automated).

```bash
# Prerequisites:
# - AWS CLI configured with credentials
# - eksctl installed: brew install weaveworks/tap/eksctl
# - kubectl installed

# 1. Deploy to EKS with eksctl (15-25 minutes)
chmod +x scripts/deploy-eks-eksctl.sh
./scripts/deploy-eks-eksctl.sh eks-solr-cluster us-east-1 default

# 2. Get LoadBalancer endpoint
kubectl get svc solr-lb -n solr

# 3. Access Solr
# http://<LB-ENDPOINT>:8983/solr
```

**What eksctl Does:**
- ✅ Creates VPC with subnets, NAT gateways, security groups
- ✅ Create EKS cluster with Fargate
- ✅ Installs EBS CSI Driver automatically
- ✅ Configures all IAM roles
- ✅ Deploys Solr StatefulSet
- ✅ Sets up LoadBalancer for external access

**All in one command!**

## Architecture

### Local (Podman)
```
MacBook M1
└── Podman Container
    └── Solr 9.4
        └── Local Volume: data/solr (50GB)
```

### Production (EKS Fargate)
```
AWS Region
└── VPC (10.0.0.0/16)
    ├── Public Subnets (NAT Gateways)
    ├── Private Subnets (Fargate Tasks)
    ├── EKS Cluster (Kubernetes 1.28)
    │   └── Fargate Profile (solr namespace)
    │       └── StatefulSet: solr
    │           └── Pod: solr-0
    │               └── Volume: EBS gp3 (50Gi, 3000 IOPS)
    └── Network Load Balancer
        └── Port 8983 → Solr Service
```

## Project Structure

```
eks-fargate-solr/
├── k8s/                           # Kubernetes manifests
│   ├── solr-namespace.yaml        # Namespace
│   ├── solr-storage.yaml          # StorageClass & PVC
│   ├── solr-statefulset.yaml      # StatefulSet & Services
│   ├── solr-configmap.yaml        # Configuration
│   └── ebs-csi-driver.yaml        # EBS CSI RBAC
│
├── infra/                         # Infrastructure configuration
│   └── eks-cluster-config.yaml   # eksctl cluster config
│
├── local/                         # Podman deployment
│   ├── docker-compose.yaml        # Docker Compose config
│   ├── Dockerfile                 # Solr image
│   ├── health-check.sh            # Health check
│   └── solr.xml                   # Configuration
│
├── scripts/                       # Automation
│   ├── deploy-local-podman.sh    # Local Podman deployment
│   ├── deploy-local-k8s.sh       # Local KIND deployment
│   └── deploy-eks-eksctl.sh      # EKS deployment (eksctl)
│
├── docs/                          # Documentation
│   ├── SETUP_AND_DEPLOYMENT.md   # Complete setup guide
│   ├── EKSCTL_GUIDE.md           # eksctl guide
│   ├── ARCHITECTURE_AND_NETWORKING.md # Architecture
│   ├── TESTING_GUIDE.md          # Testing procedures
│   └── QUICK_REFERENCE.md        # Quick commands
│
└── README.md                      # This file
```

## Prerequisites

### For All Deployments
- AWS Account with appropriate permissions
- AWS CLI v2 configured
- kubectl installed

### For EKS Deployment (eksctl)
- eksctl installed: `brew install weaveworks/tap/eksctl`
- AWS credentials configured

### For Local Testing (M1 Mac)
- Podman installed: `brew install podman`
- Docker Compose: `pip install podman-compose`

## Deployment Options

### 1. Local Podman (Development/Testing)

Perfect for:
- ✅ Testing configurations locally
- ✅ Learning Solr and EKS setup
- ✅ Quick iterative development
- ✅ M1 Mac development

Time to deploy: ~2-3 minutes

```bash
./scripts/deploy-local-podman.sh
# Access: http://localhost:8983/solr
```

### 2. Local Kubernetes KIND (Testing)

Perfect for:
- ✅ Testing full Kubernetes setup locally
- ✅ Testing EBS storage mechanisms
- ✅ Testing services and networking

Time to deploy: ~5-10 minutes

```bash
./scripts/deploy-local-k8s.sh
# Access: http://localhost:8983/solr
```

### 3. AWS EKS Fargate (Production) - Using eksctl

Perfect for:
- ✅ Production deployments
- ✅ High availability
- ✅ Managed Kubernetes
- ✅ Simple cluster management

Time to deploy: ~15-25 minutes

```bash
./scripts/deploy-eks-eksctl.sh eks-solr-cluster us-east-1 default
# Access: LoadBalancer endpoint
```

**Why eksctl?**
- Simpler than CloudFormation or Terraform
- Single YAML configuration file
- Automatic VPC, security groups, NAT setup
- Built-in add-on management
- AWS CLI native

## Quick Testing Guide

### Local Podman Testing

```bash
# 1. Check container status
cd local && podman-compose ps

# 2. Create test collection
curl -X GET 'http://localhost:8983/solr/admin/collections?action=CREATE&name=docs&numShards=1&replicationFactor=1'

# 3. Add test document
curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/docs/update?commit=true' \
  -d '{
    "add": {"doc": {"id": "1", "title": "Test Doc"}}
  }'

# 4. Query data
curl 'http://localhost:8983/solr/docs/select?q=*:*'

# 5. Test persistence
podman-compose down && sleep 5 && podman-compose up -d

# 6. Query again (data persists)
curl 'http://localhost:8983/solr/docs/select?q=*:*'
```

### EKS Deployment Testing

```bash
# 1. Check cluster
kubectl cluster-info
kubectl get nodes

# 2. Check pod status
kubectl get pods -n solr
kubectl describe pod solr-0 -n solr

# 3. Check storage
kubectl get pvc -n solr
kubectl get pv

# 4. Port forward for testing
kubectl port-forward solr-0 8983:8983 -n solr &
curl http://localhost:8983/solr

# 5. Create test collection
LB=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl -X GET "http://$LB:8983/solr/admin/collections?action=CREATE&name=data&numShards=1"

# 6. Test pod failover
kubectl delete pod solr-0 -n solr
kubectl wait --for=condition=ready pod solr-0 -n solr --timeout=300s

# 7. Verify data persisted
curl -X GET "http://$LB:8983/solr/data/select?q=*:*"
```

## Configuration

### Storage Configuration

**Current Settings:**
- Type: gp3 (General Purpose v3)
- Size: 50Gi
- IOPS: 3000
- Throughput: 125 MB/s
- Encryption: Enabled
- Backup: Snapshots recommended

**To Modify:**
Edit [k8s/solr-storage.yaml](k8s/solr-storage.yaml) or [local/docker-compose.yaml](local/docker-compose.yaml)

### Resource Limits

**Solr Pod:**
- Requests: 512Mi RAM, 250m CPU
- Limits: 2Gi RAM, 1000m CPU

**To Modify:**
Edit [k8s/solr-statefulset.yaml](k8s/solr-statefulset.yaml)

### Network Configuration

**Ports:**
- Solr: 8983 (HTTP)

**Security & Networking (eksctl):**
- VPC CIDR: 10.0.0.0/16 (configurable)
- Solr port open from VPC internal
- Solr port open from internet via NLB
- All networking configured automatically by eksctl

**To Modify:**
Edit [infra/eks-cluster-config.yaml](infra/eks-cluster-config.yaml) and rerun deployment

**Detailed Guide:**
See [docs/EKSCTL_GUIDE.md](docs/EKSCTL_GUIDE.md) for cluster customization

## Production Deployment Checklist

- [ ] Review architecture documentation
- [ ] Adjust storage size based on data needs
- [ ] Configure monitoring and logging
- [ ] Set up automated backups/snapshots
- [ ] Configure Solr replication if needed
- [ ] Test failover scenarios
- [ ] Set up security policies (network, RBAC)
- [ ] Configure DNS (Route53)
- [ ] Set up CI/CD pipelines
- [ ] Document runbooks for operations

## Monitoring & Maintenance

### Key Metrics to Monitor

```bash
# Pod metrics
kubectl top pod -n solr

# Resource usage
kubectl describe node

# EBS volume usage
aws ec2 describe-volumes --region us-east-1

# Solr metrics
curl http://localhost:8983/solr/admin/metrics
```

### Common Operations

```bash
# View logs
kubectl logs solr-0 -n solr

# Execute command in pod
kubectl exec solr-0 -n solr -- solr version

# Port forward for debugging
kubectl port-forward solr-0 8983:8983 -n solr

# Scale resources (prepare StatefulSet for HA)
kubectl scale statefulset solr --replicas=3 -n solr

# Update configuration
kubectl edit statefulset solr -n solr

# Backup data
kubectl exec solr-0 -n solr -- tar czf /var/solr/data/backup.tar.gz /var/solr/data/
kubectl cp solr/solr-0:/var/solr/data/backup.tar.gz backup.tar.gz
```

## Troubleshooting

### Pod Won't Start

```bash
# Check events
kubectl describe pod solr-0 -n solr

# Check logs
kubectl logs solr-0 -n solr --tail=50

# Common causes:
# - PVC not bound: Check StorageClass and EBS CSI driver
# - Insufficient memory: Check Fargate resource allocation
# - Image pull error: Check image availability
```

### Storage Issues

```bash
# PVC pending
kubectl describe pvc solr-data-pvc -n solr

# Check StorageClass
kubectl get storageclass
kubectl describe sc ebs-sc

# Check EBS CSI driver
kubectl get pods -n kube-system | grep ebs
```

For comprehensive troubleshooting, see [docs/SETUP_AND_DEPLOYMENT.md](docs/SETUP_AND_DEPLOYMENT.md#troubleshooting)

## Cost Estimation

### Local Podman
- No AWS costs
- Just MacBook resources

### EKS Fargate (Approximate Monthly)
- EKS Cluster: ~$73
- Fargate (0.5 vCPU, 2GB RAM): ~$35
- EBS Storage (50Gi gp3): ~$5-10
- Data Transfer (varies): ~$0-50
- **Total: ~$110-170/month**

*Note: Pricing for us-east-1 region, subject to change*

## Security Considerations

### Implemented
✅ VPC isolation  
✅ Security Groups per layer  
✅ Non-root container user  
✅ Read-only root filesystem  
✅ EBS encryption  
✅ Encrypted communication  

### Recommended for Production
- [ ] Pod Security Policies/Standards
- [ ] RBAC policies
- [ ] Network policies (Calico)
- [ ] Secrets management (Secrets Manager)
- [ ] WAF for NLB
- [ ] Audit logging
- [ ] Regular security scans

## Documentation

- **[SETUP_AND_DEPLOYMENT.md](docs/SETUP_AND_DEPLOYMENT.md)** - Complete setup guide with detailed instructions
- **[ARCHITECTURE_AND_NETWORKING.md](docs/ARCHITECTURE_AND_NETWORKING.md)** - Architecture deep dive and networking details

## Support & Issues

For issues or questions:

1. Check the [Troubleshooting](docs/SETUP_AND_DEPLOYMENT.md#troubleshooting) section
2. Review the [Architecture Documentation](docs/ARCHITECTURE_AND_NETWORKING.md)
3. Check pod logs and events
4. Review AWS CloudFormation stack events

## Contributing

Contributions welcome! Areas for enhancement:

- Additional monitoring examples
- Automated backup/restore procedures
- Multi-replica Solr setup
- Terraform templates
- Helm charts
- CI/CD integration examples

## License

This project is provided as-is for use with AWS and Solr.

## Roadmap

- [ ] Terraform alternative templates
- [ ] Helm charts for deployment
- [ ] Multi-node Solr cluster setup
- [ ] Automated backup/restore
- [ ] Monitoring dashboard samples
- [ ] CI/CD pipeline examples
- [ ] Disaster recovery runbooks

## Technology Stack

| Component | Version |
|-----------|---------|
| Apache Solr | 9.4 |
| Kubernetes (EKS) | 1.28 |
| AWS | Latest |
| EBS CSI Driver | v1.24.0 |
| Base OS | Linux |

---

**Version**: 1.0.0  
**Last Updated**: February 2026  
**Status**: Production Ready  
**Tested On**: macOS M1, AWS EKS Fargate

**Get Started**: `chmod +x scripts/*.sh` then choose your deployment option above!
