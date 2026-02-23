# Quick Reference & Cheat Sheet

## Quick Commands

### Local Podman Deployment

```bash
# Setup
cd eks-fargate-solr/local
podman-compose up -d          # Start
podman-compose logs -f        # View logs
podman-compose ps             # Check status
podman-compose down           # Stop

# Test
curl http://localhost:8983/solr            # UI
curl http://localhost:8983/solr/api        # API

# Clean
rm -rf data/solr/            # Delete data
podman-compose down -v       # Remove volumes
```

### Kubernetes/EKS Commands

```bash
# Cluster
kubectl cluster-info
kubectl get nodes
kubectl top nodes

# Solr Namespace
kubectl get all -n solr
kubectl get pods -n solr
kubectl get svc -n solr
kubectl get pvc -n solr
kubectl get pv

# Pod Management
kubectl describe pod solr-0 -n solr
kubectl logs solr-0 -n solr
kubectl logs solr-0 -n solr -f              # Follow logs
kubectl exec solr-0 -n solr -- solr version # Run command

# Debugging
kubectl port-forward solr-0 8983:8983 -n solr &
kubectl debug pod solr-0 -n solr
kubectl get events -n solr
```

### Testing

```bash
# Collection Management
curl 'http://localhost:8983/solr/admin/collections?action=CREATE&name=test&numShards=1'
curl 'http://localhost:8983/solr/admin/collections?action=LIST'
curl 'http://localhost:8983/solr/admin/collections?action=DELETE&name=test'

# Data Operations
# Create
curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/test/update?commit=true' \
  -d '{
    "add": {"doc": {"id": "1", "title": "Test"}}
  }'

# Query
curl 'http://localhost:8983/solr/test/select?q=*:*'
curl 'http://localhost:8983/solr/test/select?q=title:Test'

# Delete
curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/test/update?commit=true' \
  -d '{"delete": {"id": "1"}}'
```

## Directory Quick Reference

| Path | Purpose |
|------|---------|
| `k8s/` | Kubernetes manifests for Solr |
| `infra/` | CloudFormation templates |
| `local/` | Podman/Docker Compose setup |
| `scripts/` | Deployment automation |
| `docs/` | Complete documentation |

## Files Quick Reference

| File | Purpose |
|------|---------|
| `k8s/solr-namespace.yaml` | Namespace definition |
| `k8s/solr-storage.yaml` | EBS storage & PVC |
| `k8s/solr-statefulset.yaml` | Solr deployment |
| `infra/eks-cluster-config.yaml` | eksctl cluster config |
| `local/docker-compose.yaml` | Podman compose |
| `scripts/deploy-local-podman.sh` | Local deployment |
| `scripts/deploy-eks-eksctl.sh` | EKS deployment (eksctl) |

## Environment Variables

```bash
# For deployment scripts
export AWS_REGION=us-east-1
export AWS_PROFILE=default
export PROJECT_NAME=eks-solr

# For Solr
export SOLR_JAVA_MEM="-Xms512m -Xmx1024m"
export SOLR_HOME=/var/solr
```

## Port Reference

| Service | Port | Protocol | Access |
|---------|------|----------|--------|
| Solr UI | 8983 | HTTP | Via LoadBalancer |
| Solr API | 8983 | HTTP | Via LoadBalancer |
| EKS API | 443 | HTTPS | AWS API |

## Security Groups

### Inbound Rules (Important)

```
Solr Port (8983):
  - From: VPC CIDR (10.0.0.0/16) - Internal
  - From: 0.0.0.0/0 - External (via NLB)

HTTPS (443):
  - From: 0.0.0.0/0 - Cluster control

SSH (22): Optional
  - From: 0.0.0.0/0 - Debugging
```

## Troubleshooting Quick Fixes

```bash
# Pod won't start
kubectl describe pod solr-0 -n solr    # Check why
kubectl delete pod solr-0 -n solr      # Force restart

# Can't connect
kubectl port-forward solr-0 8983:8983 -n solr &
curl http://localhost:8983/solr        # Test

# Storage issues
kubectl describe pvc solr-data-pvc -n solr
kubectl get pv
kubectl describe sc ebs-sc

# Network issues
kubectl exec solr-0 -n solr -- nslookup solr
kubectl get services -n solr
kubectl get endpoints -n solr
```

## Performance Tuning

### Solr JVM Heap

Edit `k8s/solr-statefulset.yaml`:
```yaml
env:
- name: SOLR_JAVA_MEM
  value: "-Xms2g -Xmx4g"  # Adjust as needed
```

### Container Resources

```yaml
resources:
  requests:
    memory: "1Gi"
    cpu: "500m"
  limits:
    memory: "4Gi"
    cpu: "2000m"
```

### EBS Storage

```yaml
parameters:
  IOPS: "5000"              # Increase for high I/O
  throughput: "250"         # Increase for higher throughput
```

## Backup & Restore

```bash
# Manual backup (local)
tar -czf solr-backup-$(date +%Y%m%d).tar.gz local/data/solr/

# Manual backup (EKS)
kubectl exec solr-0 -n solr -- tar czf /tmp/backup.tar.gz /var/solr/data/
kubectl cp solr/solr-0:/tmp/backup.tar.gz backup.tar.gz

# EBS snapshot
aws ec2 create-snapshot --volume-id vol-xxxxx --description "Solr backup"
```

## Monitoring

```bash
# Pod metrics
kubectl top pod -n solr

# Node metrics
kubectl top nodes

# Solr metrics
curl http://localhost:8983/solr/admin/metrics?registry=solr.core.test

# EBS metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/EBS \
  --metric-name VolumeReadBytes \
  --dimensions Name=VolumeId,Value=vol-xxxxx \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

## Cost Optimization

```bash
# Check current costs
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics "UnblendedCost" \
  --group-by Type=DIMENSION,Key=SERVICE
```

## Deployment Timelines

| Deployment | Time |
|------------|------|
| Local Podman | ~2-3 min |
| Local KIND | ~5-10 min |
| EKS Full | ~30-40 min |
| Pod Start | ~30-60 sec |
| Pod Restart | ~30-60 sec |

## Key Metrics

```
Pod CPU:        0.05-0.5 cores (depends on load)
Pod Memory:     500-1500 MB (depends on index size)
EBS IOPS:       100-3000 (with gp3)
Latency:        < 100ms average
Availability:   99.9%+ with HA setup
```

## Documentation Quick Links

- [Full Setup Guide](SETUP_AND_DEPLOYMENT.md)
- [Architecture Details](ARCHITECTURE_AND_NETWORKING.md)
- [Testing Guide](TESTING_GUIDE.md)
- [Solr Official Docs](https://solr.apache.org/guide/)
- [EKS Documentation](https://docs.aws.amazon.com/eks/)

## Common Issues & Solutions

| Issue | Solution |
|-------|----------|
| Pod pending | Check PVC status, StorageClass exists |
| LoadBalancer endpoint pending | Wait 5-10min, check target health |
| Data lost after restart | Verify PVC is mounted |
| High latency | Check pod/node resources |
| Connection refused | Check security groups |
| Image pull error | Check ECR access |

---

**Last Updated**: February 2026
