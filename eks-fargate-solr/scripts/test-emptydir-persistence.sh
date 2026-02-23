#!/bin/bash

# Test emptyDir data persistence (or lack thereof) with pod restart
# This demonstrates the difference between emptyDir and persistent volumes

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

TEST_NAMESPACE="solr-test"
TEST_POD="solr-test-emptydir"
TEST_FILE="/var/solr/test-data.txt"
TEST_DATA="Test data written at $(date)"

echo -e "${BLUE}=========================================="
echo "emptyDir Persistence Test"
echo "==========================================${NC}"
echo ""

# Setup
echo -e "${YELLOW}[*] Setting up test environment...${NC}"

# Create test namespace if it doesn't exist
kubectl create namespace "$TEST_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}[✓] Test namespace ready${NC}"
echo ""

# Deploy test pod with emptyDir
echo -e "${YELLOW}[*] Deploying test pod with emptyDir...${NC}"
cat > /tmp/test-emptydir-pod.yaml <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $TEST_POD
  namespace: $TEST_NAMESPACE
  labels:
    test: emptydir-persistence
spec:
  containers:
  - name: solr-test
    image: solr:9.4
    imagePullPolicy: IfNotPresent
    command: 
      - /bin/bash
      - -c
      - |
        # Create test data
        echo "$TEST_DATA" > $TEST_FILE
        echo "[INFO] Data written to $TEST_FILE"
        echo "[INFO] File contents: \$(cat $TEST_FILE)"
        
        # Keep pod running
        while true; do
          sleep 60
          # Optionally check if file still exists
          if [ -f "$TEST_FILE" ]; then
            echo "[INFO] \$(date): File still exists with content: \$(cat $TEST_FILE)"
          else
            echo "[ERROR] \$(date): Test file has disappeared!"
          fi
        done
    resources:
      requests:
        memory: "256Mi"
        cpu: "100m"
      limits:
        memory: "512Mi"
        cpu: "500m"
    volumeMounts:
    - name: test-storage
      mountPath: /var/solr
  
  volumes:
  - name: test-storage
    emptyDir: {}
  
  restartPolicy: Always
  terminationGracePeriodSeconds: 10
EOF

kubectl apply -f /tmp/test-emptydir-pod.yaml
echo -e "${GREEN}[✓] Test pod deployed${NC}"
echo ""

# Wait for pod to be ready
echo -e "${YELLOW}[*] Waiting for pod to be ready...${NC}"
kubectl wait --for=condition=ready pod "$TEST_POD" -n "$TEST_NAMESPACE" --timeout=120s 2>/dev/null || {
    echo -e "${YELLOW}[!] Pod not ready. Checking status...${NC}"
    kubectl describe pod "$TEST_POD" -n "$TEST_NAMESPACE"
    exit 1
}
echo -e "${GREEN}[✓] Pod is ready${NC}"
echo ""

# Get initial pod ID
echo -e "${YELLOW}[*] Recording initial pod state...${NC}"
INITIAL_POD_ID=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.metadata.uid}')
INITIAL_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.status.containerStatuses[0].restartCount}')
echo -e "${GREEN}[✓] Initial Pod UID: $INITIAL_POD_ID${NC}"
echo -e "${GREEN}[✓] Initial Restart Count: $INITIAL_RESTART_COUNT${NC}"
echo ""

# Verify file exists before restart
echo -e "${YELLOW}[*] Verifying test file exists in running pod...${NC}"
if kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- test -f "$TEST_FILE"; then
    FILE_CONTENT=$(kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- cat "$TEST_FILE")
    echo -e "${GREEN}[✓] Test file exists with content:${NC}"
    echo "    $FILE_CONTENT"
else
    echo -e "${RED}[!] Test file does not exist${NC}"
    exit 1
fi
echo ""

# Get pod name for later reference
INITIAL_POD_NAME=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.metadata.name}')

# Simulate pod restart by deleting the pod
echo -e "${YELLOW}[*] Triggering pod restart by terminating container...${NC}"
echo "    Sending SIGTERM to main process..."
kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- kill 1 || true
sleep 5
echo ""

# Wait for pod to restart
echo -e "${YELLOW}[*] Waiting for pod to restart (max 180s)...${NC}"
START_TIME=$SECONDS
while true; do
    CURRENT_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null || echo "$INITIAL_RESTART_COUNT")
    
    if [ "$CURRENT_RESTART_COUNT" -gt "$INITIAL_RESTART_COUNT" ]; then
        echo -e "${GREEN}[✓] Pod has restarted (Restart Count: $CURRENT_RESTART_COUNT)${NC}"
        break
    fi
    
    ELAPSED=$((SECONDS - START_TIME))
    if [ $ELAPSED -gt 180 ]; then
        echo -e "${RED}[!] Pod did not restart within timeout${NC}"
        kubectl describe pod "$TEST_POD" -n "$TEST_NAMESPACE"
        exit 1
    fi
    
    echo -n "."
    sleep 2
done
echo ""
sleep 5  # Give pod time to fully start up
echo ""

# Check if file still exists after restart
echo -e "${YELLOW}[*] Checking if test file persists after pod restart...${NC}"
echo "    (This should fail with emptyDir - proving data loss)${NC}"
echo ""

if kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- test -f "$TEST_FILE" 2>/dev/null; then
    FILE_CONTENT=$(kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- cat "$TEST_FILE" 2>/dev/null || echo "N/A")
    echo -e "${YELLOW}[!] UNEXPECTED: Test file still exists!${NC}"
    echo "    This should not happen with emptyDir"
    echo "    Content: $FILE_CONTENT"
    echo ""
    echo -e "${YELLOW}[*] Possible reasons:${NC}"
    echo "    1. Pod was not actually restarted"
    echo "    2. Using PVC instead of emptyDir"
    echo "    3. Pod restart failed"
    exit 1
else
    echo -e "${GREEN}[✓] Data persistence confirmed: File DOES NOT exist after pod restart${NC}"
    echo ""
    echo -e "${BLUE}RESULT: emptyDir did NOT persist data (as expected)${NC}"
    echo ""
fi

# Show detailed status
echo -e "${YELLOW}[*] Pod restart details:${NC}"
FINAL_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.status.containerStatuses[0].restartCount}')
CURRENT_POD_ID=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.metadata.uid}')
START_TIME=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.status.containerStatuses[0].state.running.startedAt}')

echo "  Initial Pod UID: $INITIAL_POD_ID"
echo "  Current Pod UID: $CURRENT_POD_ID"
echo "  Total Restarts: $FINAL_RESTART_COUNT"
echo "  Last Start Time: $START_TIME"
echo ""

# Container restart duration
echo -e "${YELLOW}[*] Container status before and after:${NC}"
kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.status.containerStatuses[0]}' | jq '.' || true
echo ""

# Cleanup
echo -e "${YELLOW}[*] Cleaning up test resources...${NC}"
read -p "Delete test pod and namespace? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    kubectl delete pod "$TEST_POD" -n "$TEST_NAMESPACE" --ignore-not-found
    kubectl delete namespace "$TEST_NAMESPACE" --ignore-not-found
    echo -e "${GREEN}[✓] Test resources cleaned up${NC}"
else
    echo -e "${YELLOW}[*] Keeping test resources for manual inspection${NC}"
    echo "    Pod: $TEST_POD in namespace $TEST_NAMESPACE"
    echo "    Manual cleanup:"
    echo "      kubectl delete pod $TEST_POD -n $TEST_NAMESPACE"
    echo "      kubectl delete namespace $TEST_NAMESPACE"
fi
echo ""

# Summary
echo -e "${GREEN}=========================================="
echo "emptyDir Persistence Test Complete"
echo "==========================================${NC}"
echo ""
echo -e "${BLUE}Conclusion:${NC}"
echo "  emptyDir storage is temporary and does NOT persist data"
echo "  when pods are restarted or replaced."
echo ""
echo -e "${BLUE}Next Step - To test EBS persistence:${NC}"
echo "  1. Run the storage setup script:"
echo "     bash $SCRIPT_DIR/setup-ebs-csi-iam.sh"
echo ""
echo "  2. Apply the EBS StorageClass and PVC:"
echo "     kubectl apply -f $PROJECT_DIR/k8s/solr-storage.yaml"
echo ""
echo "  3. Deploy StatefulSet with EBS:"
echo "     kubectl apply -f $PROJECT_DIR/k8s/solr-statefulset.yaml"
echo ""
echo "  4. Test EBS persistence:"
echo "     bash $SCRIPT_DIR/test-ebs-persistence.sh"
echo ""

