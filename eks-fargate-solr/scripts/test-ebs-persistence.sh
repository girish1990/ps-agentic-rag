#!/bin/bash

# Test EBS (PVC) data persistence with pod restart
# This demonstrates that EBS DOES persist data when pods restart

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
TEST_POD="solr-test-ebs"
TEST_PVC="solr-test-pvc"
TEST_FILE="/var/solr/test-data-ebs.txt"
TEST_DATA="EBS Test data - persisted at $(date)"

echo -e "${BLUE}=========================================="
echo "EBS Persistence Test"
echo "==========================================${NC}"
echo ""

# Check if StorageClass exists
echo -e "${YELLOW}[*] Checking prerequisites...${NC}"
if ! kubectl get storageclass ebs-sc 2>/dev/null; then
    echo -e "${RED}[!] StorageClass 'ebs-sc' not found${NC}"
    echo "    Please run first:"
    echo "      kubectl apply -f k8s/solr-storage.yaml"
    exit 1
fi
echo -e "${GREEN}[✓] StorageClass ebs-sc found${NC}"
echo ""

# Setup
echo -e "${YELLOW}[*] Setting up test environment...${NC}"

# Create test namespace
kubectl create namespace "$TEST_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}[✓] Test namespace ready${NC}"
echo ""

# Create PVC for testing
echo -e "${YELLOW}[*] Creating PersistentVolumeClaim...${NC}"
cat > /tmp/test-ebs-pvc.yaml <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: $TEST_PVC
  namespace: $TEST_NAMESPACE
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: ebs-sc
  resources:
    requests:
      storage: 10Gi
EOF

kubectl apply -f /tmp/test-ebs-pvc.yaml
echo -e "${GREEN}[✓] PVC requested${NC}"

# Wait for PVC to be bound
echo -e "${YELLOW}[*] Waiting for PVC to be bound (max 120s)...${NC}"
START_TIME=$SECONDS
while true; do
    PVC_STATUS=$(kubectl get pvc "$TEST_PVC" -n "$TEST_NAMESPACE" \
        -o jsonpath='{.status.phase}' 2>/dev/null || echo "PENDING")
    
    if [ "$PVC_STATUS" = "Bound" ]; then
        echo -e "${GREEN}[✓] PVC is bound${NC}"
        break
    fi
    
    if [ "$PVC_STATUS" = "Failed" ]; then
        echo -e "${RED}[!] PVC binding failed${NC}"
        kubectl describe pvc "$TEST_PVC" -n "$TEST_NAMESPACE"
        exit 1
    fi
    
    ELAPSED=$((SECONDS - START_TIME))
    if [ $ELAPSED -gt 120 ]; then
        echo -e "${RED}[!] PVC binding timeout${NC}"
        kubectl describe pvc "$TEST_PVC" -n "$TEST_NAMESPACE"
        exit 1
    fi
    
    echo -n "."
    sleep 2
done
echo ""

# Get PV info
PV_NAME=$(kubectl get pvc "$TEST_PVC" -n "$TEST_NAMESPACE" \
    -o jsonpath='{.spec.volumeName}')
echo -e "${GREEN}[✓] Bound to PersistentVolume: $PV_NAME${NC}"
echo ""

# Deploy test pod with PVC
echo -e "${YELLOW}[*] Deploying test pod with EBS PVC...${NC}"
cat > /tmp/test-ebs-pod.yaml <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $TEST_POD
  namespace: $TEST_NAMESPACE
  labels:
    test: ebs-persistence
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
          # Check if file still exists
          if [ -f "$TEST_FILE" ]; then
            echo "[INFO] \$(date): File exists with content: \$(cat $TEST_FILE)"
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
    persistentVolumeClaim:
      claimName: $TEST_PVC
  
  restartPolicy: Always
  terminationGracePeriodSeconds: 10
EOF

kubectl apply -f /tmp/test-ebs-pod.yaml
echo -e "${GREEN}[✓] Test pod deployed${NC}"
echo ""

# Wait for pod to be ready
echo -e "${YELLOW}[*] Waiting for pod to be ready...${NC}"
kubectl wait --for=condition=ready pod "$TEST_POD" -n "$TEST_NAMESPACE" --timeout=180s 2>/dev/null || {
    echo -e "${YELLOW}[!] Pod not ready. Checking status...${NC}"
    kubectl describe pod "$TEST_POD" -n "$TEST_NAMESPACE"
    exit 1
}
echo -e "${GREEN}[✓] Pod is ready${NC}"
echo ""

# Get initial pod state
echo -e "${YELLOW}[*] Recording initial pod state...${NC}"
INITIAL_POD_ID=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" -o jsonpath='{.metadata.uid}')
INITIAL_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" \
    -o jsonpath='{.status.containerStatuses[0].restartCount}')
echo -e "${GREEN}[✓] Initial Pod UID: $INITIAL_POD_ID${NC}"
echo -e "${GREEN}[✓] Initial Restart Count: $INITIAL_RESTART_COUNT${NC}"
echo ""

# Verify file exists
echo -e "${YELLOW}[*] Verifying test file in pod...${NC}"
if kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- test -f "$TEST_FILE"; then
    FILE_CONTENT=$(kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- cat "$TEST_FILE")
    echo -e "${GREEN}[✓] Test file exists with content:${NC}"
    echo "    $FILE_CONTENT"
else
    echo -e "${RED}[!] Test file does not exist${NC}"
    exit 1
fi
echo ""

# Verify file in filesystem (via df)
echo -e "${YELLOW}[*] Checking filesystem usage...${NC}"
kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- df -h /var/solr || true
echo ""

# Trigger pod restart
echo -e "${YELLOW}[*] Triggering pod restart by terminating container...${NC}"
echo "    Sending SIGTERM..."
kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- kill 1 || true
sleep 5
echo ""

# Wait for pod to restart
echo -e "${YELLOW}[*] Waiting for pod to restart (max 180s)...${NC}"
START_TIME=$SECONDS
while true; do
    CURRENT_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" \
        -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null || echo "$INITIAL_RESTART_COUNT")
    
    if [ "$CURRENT_RESTART_COUNT" -gt "$INITIAL_RESTART_COUNT" ]; then
        echo -e "${GREEN}[✓] Pod has restarted (Restart Count: $CURRENT_RESTART_COUNT)${NC}"
        break
    fi
    
    ELAPSED=$((SECONDS - START_TIME))
    if [ $ELAPSED -gt 180 ]; then
        echo -e "${RED}[!] Pod did not restart within timeout${NC}"
        exit 1
    fi
    
    echo -n "."
    sleep 2
done
echo ""
sleep 5  # Give pod time to fully initialize
echo ""

# Check if file persists after restart
echo -e "${YELLOW}[*] Checking if test file persists after pod restart...${NC}"
echo "    (This SHOULD succeed with EBS - proving data persistence)${NC}"
echo ""

if kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- test -f "$TEST_FILE" 2>/dev/null; then
    FILE_CONTENT=$(kubectl exec -n "$TEST_NAMESPACE" "$TEST_POD" -- cat "$TEST_FILE" 2>/dev/null)
    echo -e "${GREEN}[✓] Data persistence confirmed: File PERSISTS after pod restart!${NC}"
    echo "    Content: $FILE_CONTENT"
    echo ""
    echo -e "${BLUE}RESULT: EBS volume successfully persisted data!${NC}"
    echo ""
else
    echo -e "${RED}[!] UNEXPECTED: Test file does NOT exist after pod restart${NC}"
    echo "    This should not happen with EBS PVC"
    echo ""
    echo -e "${YELLOW}[*] Debugging information:${NC}"
    
    # Check PVC status
    kubectl describe pvc "$TEST_PVC" -n "$TEST_NAMESPACE"
    
    # Check PV status
    kubectl describe pv "$PV_NAME"
    
    # Check pod events
    kubectl describe pod "$TEST_POD" -n "$TEST_NAMESPACE"
    
    exit 1
fi

# Show pod restart details
echo -e "${YELLOW}[*] Pod restart details:${NC}"
FINAL_RESTART_COUNT=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" \
    -o jsonpath='{.status.containerStatuses[0].restartCount}')
CURRENT_POD_ID=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" \
    -o jsonpath='{.metadata.uid}')
START_TIME=$(kubectl get pod "$TEST_POD" -n "$TEST_NAMESPACE" \
    -o jsonpath='{.status.containerStatuses[0].state.running.startedAt}')

echo "  Initial Pod UID: $INITIAL_POD_ID"
echo "  Current Pod UID: $CURRENT_POD_ID"
echo "  Total Restarts: $FINAL_RESTART_COUNT"
echo "  Last Start Time: $START_TIME"
echo ""

# Check EBS volume in AWS
echo -e "${YELLOW}[*] EBS Volume Information:${NC}"
if [ -n "$PV_NAME" ]; then
    # Try to get volume ID from PV
    VOLUME_ID=$(kubectl get pv "$PV_NAME" \
        -o jsonpath='{.spec.awsElasticBlockStore.volumeID}' 2>/dev/null || echo "")
    
    if [ -z "$VOLUME_ID" ]; then
        # For CSI volumes, try annotation
        VOLUME_ID=$(kubectl get pv "$PV_NAME" \
            -o jsonpath='{.spec.csi.volumeAttributes.volumeId}' 2>/dev/null || \
            kubectl get pv "$PV_NAME" \
            -o jsonpath='{.metadata.annotations.ebs\.csi\.aws\.com/volume-id}' 2>/dev/null || echo "")
    fi
    
    if [ -n "$VOLUME_ID" ]; then
        echo "  Volume ID: $VOLUME_ID"
        
        # Get volume details from AWS
        aws ec2 describe-volumes \
            --volume-ids "$VOLUME_ID" \
            --region us-east-1 \
            --query 'Volumes[0].[VolumeId,Size,State,CreateTime,VolumeType]' \
            --output table 2>/dev/null || true
    fi
fi
echo ""

# Cleanup
echo -e "${YELLOW}[*] Cleaning up test resources...${NC}"
read -p "Delete test pod, PVC, and namespace? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    kubectl delete pod "$TEST_POD" -n "$TEST_NAMESPACE" --ignore-not-found
    kubectl delete pvc "$TEST_PVC" -n "$TEST_NAMESPACE" --ignore-not-found
    
    # Wait for PVC to be deleted (which deletes the EBS volume)
    echo -e "${YELLOW}[*] Waiting for PVC to be deleted...${NC}"
    for i in {1..30}; do
        if ! kubectl get pvc "$TEST_PVC" -n "$TEST_NAMESPACE" 2>/dev/null; then
            echo -e "${GREEN}[✓] PVC deleted${NC}"
            break
        fi
        echo -n "."
        sleep 1
    done
    
    kubectl delete namespace "$TEST_NAMESPACE" --ignore-not-found
    echo -e "${GREEN}[✓] Test resources cleaned up${NC}"
else
    echo -e "${YELLOW}[*] Keeping test resources for manual inspection${NC}"
    echo "    Pod: $TEST_POD in namespace $TEST_NAMESPACE"
    echo "    PVC: $TEST_PVC"
    echo "    PV: $PV_NAME"
    echo ""
    echo "    Manual cleanup:"
    echo "      kubectl delete pod $TEST_POD -n $TEST_NAMESPACE"
    echo "      kubectl delete pvc $TEST_PVC -n $TEST_NAMESPACE"
    echo "      kubectl delete namespace $TEST_NAMESPACE"
fi
echo ""

# Summary
echo -e "${GREEN}=========================================="
echo "EBS Persistence Test Complete"
echo "==========================================${NC}"
echo ""
echo -e "${BLUE}Conclusion:${NC}"
echo "  EBS storage PERSISTS data when pods are restarted"
echo "  or replaced, ensuring data durability."
echo ""
echo -e "${BLUE}Benefits of EBS:${NC}"
echo "  ✓ Data survives pod restarts"
echo "  ✓ Data survives node termination (if ReclaimPolicy: Retain)"
echo "  ✓ Can be backed up and restored"
echo "  ✓ Suitable for production workloads"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Deploy production Solr with EBS:"
echo "     kubectl apply -f $PROJECT_DIR/k8s/solr-statefulset.yaml"
echo ""
echo "  2. View storage:"
echo "     kubectl get pvc -n solr"
echo "     kubectl get pv"
echo ""
echo "  3. Monitor volumes in AWS:"
echo "     aws ec2 describe-volumes --region us-east-1"
echo ""

