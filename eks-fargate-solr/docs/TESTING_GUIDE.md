# EKS Fargate Solr - Testing Guide

This guide provides comprehensive testing procedures for verifying the Solr deployment across local and EKS environments.

## Test Scenarios

### 1. Local Podman Deployment Testing

#### Pre-Deployment Checks

```bash
# Check Podman is running
podman ps

# Check Docker Compose compatibility
podman-compose version

# Verify port availability
lsof -i :8983 || echo "Port 8983 is free"

# Check disk space
df -h | grep /var/solr || echo "Local directory: $(pwd)/data/solr"
```

#### Deployment Verification

```bash
# 1. Deploy
cd local
podman-compose up -d

# 2. Verify container is running
podman-compose ps
podman ps | grep solr

# 3. Check logs for startup
podman-compose logs | tail -20

# 4. Test connectivity
curl -s http://localhost:8983/solr/ | head -20

# 5. Verify volume mount
podman exec solr-local ls -la /var/solr/data/
```

#### Functional Testing

```bash
# System Info
curl http://localhost:8983/solr/admin/info/system | jq '.luceneSpec.version'

# Create test collection
RESPONSE=$(curl -s -X GET 'http://localhost:8983/solr/admin/collections?action=CREATE&name=test1&numShards=1')
echo "$RESPONSE" | jq '.responseHeader.status'

# Verify collection exists
curl -s http://localhost:8983/solr/api/collections | jq '.collections | keys'

# Add documents
curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/test1/update?commit=true' \
  -d '{
    "add": [
      {"doc": {"id": "1", "title": "Document 1", "author": "Author A"}},
      {"doc": {"id": "2", "title": "Document 2", "author": "Author B"}},
      {"doc": {"id": "3", "title": "Document 3", "author": "Author A"}}
    ]
  }'

# Query documents
curl -s 'http://localhost:8983/solr/test1/select?q=*:*' | jq '.response.numFound'

# Filter query
curl -s 'http://localhost:8983/solr/test1/select?q=author:A' | jq '.response.docs'

# Faceted search
curl -s 'http://localhost:8983/solr/test1/select?q=*:*&facet=true&facet.field=author' | jq '.facet_counts'
```

#### Persistence Testing

```bash
# 1. Insert data and verify
echo "=== BEFORE RESTART ==="
curl -s 'http://localhost:8983/solr/test1/select?q=*:*' | jq '.response.numFound'

# 2. Stop container
podman-compose stop

# 3. Wait and restart
sleep 5
podman-compose start

# 4. Wait for Solr to be ready
sleep 10

# 5. Query data (should still exist)
echo "=== AFTER RESTART ==="
curl -s 'http://localhost:8983/solr/test1/select?q=*:*' | jq '.response.numFound'

# Both should return 3
```

#### Performance Testing

```bash
# Bulk insert (1000 documents)
{
  echo '{"add": ['
  for i in {1..1000}; do
    echo '{"doc": {"id": "'$i'", "title": "Document '$i'", "value": '$((RANDOM % 100))'}}'
    [ $i -lt 1000 ] && echo ','
  done
  echo ']}'
} > /tmp/bulk_docs.json

curl -X POST -H 'Content-Type: application/json' \
  'http://localhost:8983/solr/test1/update?commit=true' \
  -d @/tmp/bulk_docs.json

# Verify count
curl -s 'http://localhost:8983/solr/test1/select?q=*:*' | jq '.response.numFound'

# Query performance
time curl -s 'http://localhost:8983/solr/test1/select?q=*:*' > /dev/null
```

### 2. Local Kubernetes (KIND) Testing

#### Cluster Verification

```bash
# Cluster info
kubectl cluster-info
kubectl get nodes

# Check storage
kubectl get storageclass
kubectl get pv
kubectl get pvc -n solr

# Check pods
kubectl get pods -n solr
kubectl get pods -n kube-system | grep -E 'coredns|etcd|apiserver'
```

#### Pod Readiness

```bash
# Wait for pod ready
kubectl wait --for=condition=ready pod/solr-0 -n solr --timeout=300s

# Check pod status
kubectl get pod solr-0 -n solr -o jsonpath='{.status.conditions[*]}'

# Check resource usage
kubectl top pod solr-0 -n solr

# View events
kubectl get events -n solr
```

#### Service Testing

```bash
# List services
kubectl get svc -n solr

# Check endpoints
kubectl get endpoints -n solr

# DNS resolution test
kubectl run --rm -it test --image=busybox --restart=Never -n solr -- \
  nslookup solr.solr.svc.cluster.local
```

#### Connectivity Testing

```bash
# Port forward
kubectl port-forward solr-0 8983:8983 -n solr &

# Test locally
sleep 2
curl http://localhost:8983/solr/admin/info/system | jq '.version'

# Kill port forward
pkill -f "port-forward"

# Test from another pod
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n solr -- \
  curl http://solr:8983/solr/admin/info/system
```

### 3. EKS Fargate Deployment Testing

#### Infrastructure Verification

```bash
# AWS VPC
aws ec2 describe-vpcs --filters Name=tag:Project,Values=eks-solr

# Subnets
aws ec2 describe-subnets --filters Name=tag:Project,Values=eks-solr

# Security Groups
aws ec2 describe-security-groups --filters Name=tag:Project,Values=eks-solr

# EKS Cluster
aws eks describe-cluster --name eks-solr-cluster --region us-east-1

# Fargate Profile
aws eks describe-fargate-profile \
  --cluster-name eks-solr-cluster \
  --fargate-profile-name eks-solr-solr-profile \
  --region us-east-1
```

#### Kubernetes Cluster Verification

```bash
# Cluster access
kubectl cluster-info

# Nodes (Fargate - should show virtual nodes)
kubectl get nodes -o wide

# EBS CSI Driver
kubectl get pods -n kube-system | grep ebs

# Check add-ons
aws eks list-addons --cluster-name eks-solr-cluster --region us-east-1
```

#### Pod & Storage Verification

```bash
# Pod status
kubectl get pods -n solr
kubectl describe pod solr-0 -n solr

# PV/PVC status
kubectl get pv
kubectl get pvc -n solr
kubectl describe pvc solr-data-pvc -n solr

# Check volume attachment
aws ec2 describe-volumes --filters Name=tag:ebs.csi.aws.com/cluster,Values=true

# Pod logs
kubectl logs solr-0 -n solr --tail=50
```

#### Service & LoadBalancer Verification

```bash
# Services
kubectl get svc -n solr

# LoadBalancer details
kubectl describe svc solr-lb -n solr

# Get external IP/DNS
LB_DNS=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "LoadBalancer: $LB_DNS"

# Check NLB
aws elbv2 describe-load-balancers --region us-east-1 | jq '.LoadBalancers[] | select(.LoadBalancerName | contains("eks-solr"))'

# Target group health
aws elbv2 describe-target-health \
  --target-group-arn $(aws elbv2 describe-target-groups --query 'TargetGroups[] | [?contains(TargetGroupArn, `eks-solr`)].TargetGroupArn' --output text --region us-east-1) \
  --region us-east-1
```

#### Functional Testing (EKS)

```bash
# Get LoadBalancer endpoint
LB_DNS=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# System info
curl -s http://$LB_DNS:8983/solr/admin/info/system | jq '.solrVersion'

# Create collection
curl -X GET "http://$LB_DNS:8983/solr/admin/collections?action=CREATE&name=eks-test&numShards=1"

# Add data
curl -X POST -H 'Content-Type: application/json' \
  "http://$LB_DNS:8983/solr/eks-test/update?commit=true" \
  -d '{
    "add": [
      {"doc": {"id": "1", "title": "EKS Test 1"}},
      {"doc": {"id": "2", "title": "EKS Test 2"}}
    ]
  }'

# Query
curl -s "http://$LB_DNS:8983/solr/eks-test/select?q=*:*" | jq '.response.numFound'
```

#### Data Persistence Testing (EKS)

```bash
# 1. Document count before
DOC_COUNT=$(curl -s "http://$LB_DNS:8983/solr/eks-test/select?q=*:*" | jq '.response.numFound')
echo "Documents before: $DOC_COUNT"

# 2. Delete pod
kubectl delete pod solr-0 -n solr

# 3. Wait for new pod
kubectl wait --for=condition=ready pod/solr-0 -n solr --timeout=300s

# 4. Document count after (should be same)
NEW_COUNT=$(curl -s "http://$LB_DNS:8983/solr/eks-test/select?q=*:*" | jq '.response.numFound')
echo "Documents after: $NEW_COUNT"

# Verify
if [ "$DOC_COUNT" -eq "$NEW_COUNT" ]; then
    echo "✅ Data persistence verified!"
else
    echo "❌ Data persistence failed!"
fi
```

#### Multi-Pod Communication Testing (Future HA)

```bash
# When scaled to 3 replicas:
kubectl scale statefulset solr --replicas=3 -n solr

# Wait for all pods
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s

# Test inter-pod communication
kubectl exec solr-0 -n solr -- curl http://solr-1.solr:8983/solr/
kubectl exec solr-1 -n solr -- curl http://solr-2.solr:8983/solr/
```

### 4. Network Testing

#### Internal Network

```bash
# From within pod
kubectl exec -it solr-0 -n solr -- bash

# Inside pod:
# Ping headless service
nslookup solr.solr.svc.cluster.local

# Ping specific pod
nslookup solr-0.solr.solr.svc.cluster.local

# Test connectivity
curl http://solr:8983/solr/
curl http://solr-0.solr.solr.svc.cluster.local:8983/solr/
```

#### External Network (EKS)

```bash
# Test from local machine
LB_DNS=$(kubectl get svc solr-lb -n solr -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# DNS resolution
nslookup $LB_DNS
dig $LB_DNS

# Connectivity
curl -v http://$LB_DNS:8983/solr/

# Port test
nc -zv $LB_DNS 8983

# Latency test
time curl http://$LB_DNS:8983/solr/admin/info/system > /dev/null
```

### 5. Security Testing

#### Security Group Testing

```bash
# From pod, try accessing non-allowed ports
# This should timeout (expected)
timeout 5 nc -zv solr 22 || echo "Port 22 correctly blocked"

# Allowed port should work
curl http://localhost:8983/solr/ || echo "Port 8983 should work"

# From outside VPC (through NLB)
curl http://$LB_DNS:8983/solr/
```

#### Encryption Testing

```bash
# Verify EBS encryption
aws ec2 describe-volumes --region us-east-1 | \
  jq '.Volumes[] | select(.Tags[]? | select(.Key=="ebs.csi.aws.com/cluster")) | {VolumeId, Encrypted, KmsKeyId}'
```

## Automated Test Script

```bash
#!/bin/bash
# save as: scripts/test-deployment.sh

set -e

ENVIRONMENT="${1:-local}"  # local or eks
NAMESPACE="solr"

echo "========================================="
echo "Solr Deployment Test - $ENVIRONMENT"
echo "========================================="

# Get endpoint
if [ "$ENVIRONMENT" = "local" ]; then
    ENDPOINT="http://localhost:8983"
else
    ENDPOINT="http://$(kubectl get svc solr-lb -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'):8983"
fi

echo "Testing: $ENDPOINT"
echo ""

# Test 1: System information
echo "[Test 1] System Information"
RESPONSE=$(curl -s "$ENDPOINT/solr/admin/info/system")
VERSION=$(echo "$RESPONSE" | jq -r '.solrVersion' 2>/dev/null || echo "ERROR")
if [ "$VERSION" != "ERROR" ]; then
    echo "✅ Solr version: $VERSION"
else
    echo "❌ Failed to get system info"
    exit 1
fi

# Test 2: Create collection
echo "[Test 2] Create Collection"
RESPONSE=$(curl -s -X GET "$ENDPOINT/solr/admin/collections?action=CREATE&name=test-collection&numShards=1")
STATUS=$(echo "$RESPONSE" | jq -r '.responseHeader.status' 2>/dev/null || echo "ERROR")
if [ "$STATUS" = "0" ]; then
    echo "✅ Collection created successfully"
else
    echo "❌ Failed to create collection"
fi

# Test 3: Add documents
echo "[Test 3] Add Documents"
curl -s -X POST -H 'Content-Type: application/json' \
  "$ENDPOINT/solr/test-collection/update?commit=true" \
  -d '{
    "add": [
      {"doc": {"id": "1", "title": "Test"}},
      {"doc": {"id": "2", "title": "Document"}}
    ]
  }' > /dev/null
echo "✅ Documents added"

# Test 4: Query
echo "[Test 4] Query Documents"
NUM_DOCS=$(curl -s "$ENDPOINT/solr/test-collection/select?q=*:*" | jq '.response.numFound')
if [ "$NUM_DOCS" -eq 2 ]; then
    echo "✅ Found $NUM_DOCS documents"
else
    echo "❌ Expected 2 documents, got $NUM_DOCS"
fi

# Test 5: Persistence (local only)
if [ "$ENVIRONMENT" = "local" ]; then
    echo "[Test 5] Data Persistence"
    echo "Restarting container..."
    cd local && podman-compose restart > /dev/null 2>&1
    sleep 10
    NUM_DOCS_AFTER=$(curl -s "$ENDPOINT/solr/test-collection/select?q=*:*" | jq '.response.numFound')
    if [ "$NUM_DOCS_AFTER" -eq 2 ]; then
        echo "✅ Data persisted after restart"
    else
        echo "❌ Data lost after restart"
    fi
fi

echo ""
echo "========================================="
echo "All tests completed!"
echo "========================================="
```

## Test Checklist

### Local Podman
- [ ] Container starts without errors
- [ ] Port 8983 is accessible
- [ ] Can create collections
- [ ] Can add/query documents
- [ ] Data persists after restart

### Local Kubernetes (KIND)
- [ ] Cluster creates successfully
- [ ] Pod starts and becomes ready
- [ ] Service is accessible internally
- [ ] StorageClass and PVC work
- [ ] Data persists after pod deletion

### EKS Fargate
- [ ] VPC/Subnets created correctly
- [ ] EKS cluster created successfully
- [ ] Fargate profile active
- [ ] Pod starts on Fargate
- [ ] EBS volume attached
- [ ] LoadBalancer accessible externally
- [ ] Data persists after pod failure
- [ ] Security groups working correctly

---

**Last Updated**: February 2026
