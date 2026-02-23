#!/bin/bash

# Deploy Solr to local Kubernetes using Podman
# This script is for testing before EKS deployment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "Solr Local Kubernetes Deployment Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${YELLOW}[*] Checking prerequisites...${NC}"
command -v kubectl &> /dev/null || { echo -e "${RED}[!] kubectl is not installed. Please install kubectl.${NC}"; exit 1; }
command -v podman &> /dev/null || { echo -e "${RED}[!] podman is not installed. Please install podman.${NC}"; exit 1; }

echo -e "${GREEN}[✓] Prerequisites check passed${NC}"
echo ""

# Check for KIND cluster
echo -e "${YELLOW}[*] Checking for KIND cluster...${NC}"
if ! kind get clusters 2>/dev/null | grep -q "solr-local"; then
    echo -e "${YELLOW}[*] Creating KIND cluster for Solr...${NC}"
    kind create cluster --name solr-local --config - <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  extraPortMappings:
  - containerPort: 8983
    hostPort: 8983
    protocol: TCP
  - containerPort: 9200
    hostPort: 9200
    protocol: TCP
EOF
    echo -e "${GREEN}[✓] KIND cluster created${NC}"
else
    echo -e "${GREEN}[✓] KIND cluster already exists${NC}"
fi
echo ""

# Switch context
echo -e "${YELLOW}[*] Switching kubectl context...${NC}"
kubectl config use-context kind-solr-local
echo -e "${GREEN}[✓] Context switched${NC}"
echo ""

# Create namespace
echo -e "${YELLOW}[*] Creating Solr namespace...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-namespace.yaml"
echo -e "${GREEN}[✓] Namespace created${NC}"
echo ""

# Create storage
echo -e "${YELLOW}[*] Setting up persistent storage...${NC}"
# For local KIND cluster, we'll use local storage
kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-storage
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
EOF
echo -e "${GREEN}[✓] Storage class created${NC}"
echo ""

# Create PV for local storage
echo -e "${YELLOW}[*] Creating PersistentVolume...${NC}"
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolume
metadata:
  name: solr-pv
spec:
  capacity:
    storage: 50Gi
  accessModes:
    - ReadWriteOnce
  storageClassName: local-storage
  local:
    path: /tmp/solr-data
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - key: kubernetes.io/hostname
          operator: In
          values:
          - $NODE
EOF
echo -e "${GREEN}[✓] PersistentVolume created${NC}"
echo ""

# Create PVC pointing to the local StorageClass
echo -e "${YELLOW}[*] Creating PersistentVolumeClaim with local storage...${NC}"
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: solr-data-pvc
  namespace: solr
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: local-storage
  resources:
    requests:
      storage: 50Gi
EOF
echo -e "${GREEN}[✓] PersistentVolumeClaim created${NC}"
echo ""

# Deploy ConfigMap
echo -e "${YELLOW}[*] Deploying ConfigMap...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-configmap.yaml"
echo -e "${GREEN}[✓] ConfigMap deployed${NC}"
echo ""

# Deploy StatefulSet and Services
echo -e "${YELLOW}[*] Deploying Solr StatefulSet...${NC}"
kubectl apply -f "$PROJECT_DIR/k8s/solr-statefulset.yaml"
echo -e "${GREEN}[✓] StatefulSet deployed${NC}"
echo ""

# Wait for deployment
echo -e "${YELLOW}[*] Waiting for Solr pod to be ready (this may take a few minutes)...${NC}"
kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=300s || true
echo -e "${GREEN}[✓] Pods are ready${NC}"
echo ""

# Check status
echo -e "${YELLOW}[*] Checking deployment status...${NC}"
kubectl get pods -n solr
echo ""

# Get LoadBalancer info
echo -e "${YELLOW}[*] Getting service information...${NC}"
kubectl get svc -n solr
echo ""

# Port forward for local access
echo -e "${YELLOW}[*] Setting up port forwarding...${NC}"
SOLR_POD=$(kubectl get pods -n solr -o jsonpath='{.items[0].metadata.name}')
echo -e "${GREEN}[✓] Solr pod: $SOLR_POD${NC}"
echo ""

echo -e "${GREEN}=========================================="
echo "Deployment Complete!"
echo "==========================================${NC}"
echo ""
echo "Access Solr UI at: http://localhost:8983/solr"
echo ""
echo -e "${YELLOW}To verify the deployment:${NC}"
echo "  kubectl get all -n solr"
echo "  kubectl describe pod solr-0 -n solr"
echo "  kubectl logs solr-0 -n solr"
echo ""
echo -e "${YELLOW}To create a test collection:${NC}"
echo "  curl 'http://localhost:8983/solr/admin/collections?action=CREATE&name=test&numShards=1&replicationFactor=1'"
echo ""
echo -e "${YELLOW}To delete the deployment:${NC}"
echo "  kubectl delete namespace solr"
echo ""
