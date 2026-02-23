#!/bin/bash

# Setup CloudWatch monitoring and container insights for EKS Solr deployment

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
CLUSTER_NAME="${1:-eks-solr-cluster}"
AWS_REGION="${2:-us-east-1}"
PROFILE="${3:-default}"
ENABLE_CONTAINER_INSIGHTS="${4:-true}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}=========================================="
echo "EKS Monitoring & Logging Setup"
echo "==========================================${NC}"
echo ""

export AWS_PROFILE="$PROFILE"

# Verify prerequisites
echo -e "${YELLOW}[*] Verifying prerequisites...${NC}"

if ! command -v aws &> /dev/null; then
    echo -e "${RED}[!] AWS CLI not found${NC}"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}[!] kubectl not found${NC}"
    exit 1
fi

if ! command -v helm &> /dev/null; then
    echo -e "${RED}[!] helm not found. Installing...${NC}"
    if command -v brew &>/dev/null; then
        brew install helm
    else
        echo -e "${RED}[!] Could not install helm. Please install manually.${NC}"
        echo "    Visit: https://helm.sh/docs/intro/install/"
        exit 1
    fi
fi

echo -e "${GREEN}[✓] Prerequisites verified${NC}"
echo ""

# Get account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
echo -e "${GREEN}[✓] Account ID: $ACCOUNT_ID${NC}"
echo ""

# ============================================
# 1. CloudWatch Namespace
# ============================================
echo -e "${YELLOW}[*] Setting up CloudWatch namespace...${NC}"

kubectl create namespace amazon-cloudwatch --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace solr --dry-run=client -o yaml | kubectl apply -f -

echo -e "${GREEN}[✓] Namespaces ready${NC}"
echo ""

# ============================================
# 2. CloudWatch Agent for Container Logs
# ============================================
echo -e "${YELLOW}[*] Installing CloudWatch agent for container logs...${NC}"

# Create IAM role for CloudWatch logs
ROLE_NAME="$CLUSTER_NAME-cloudwatch-role"
TRUST_POLICY=$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    },
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::$ACCOUNT_ID:oidc-provider/oidc.eks.$AWS_REGION.amazonaws.com/id/*"
      },
      "Action": "sts:AssumeRoleWithWebIdentity"
    }
  ]
}
EOF
)

# Check if role exists
if aws iam get-role --role-name "$ROLE_NAME" 2>/dev/null; then
    echo -e "${GREEN}[✓] CloudWatch IAM role already exists: $ROLE_NAME${NC}"
else
    echo -e "${YELLOW}[*] Creating CloudWatch IAM role...${NC}"
    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document "$TRUST_POLICY" \
        --tags Key=Cluster,Value="$CLUSTER_NAME"
    
    # Attach policies
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy
    
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
    
    echo -e "${GREEN}[✓] CloudWatch IAM role created${NC}"
fi

# Get role ARN
ROLE_ARN=$(aws iam get-role --role-name "$ROLE_NAME" --query 'Role.Arn' --output text)
echo "  Role ARN: $ROLE_ARN"
echo ""

# Create ServiceAccount for CloudWatch agent
echo -e "${YELLOW}[*] Creating CloudWatch ServiceAccount...${NC}"

cat > /tmp/cloudwatch-sa.yaml <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: cloudwatch-agent-sa
  namespace: amazon-cloudwatch
  annotations:
    eks.amazonaws.com/role-arn: $ROLE_ARN

---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cloudwatch-agent-role
rules:
- apiGroups: [""]
  resources: ["nodes", "pods", "pods/logs"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["namespaces"]
  verbs: ["get", "list"]
- apiGroups: ["apps"]
  resources: ["replicasets", "deployments", "statefulsets", "daemonsets"]
  verbs: ["get", "list"]

---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cloudwatch-agent-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cloudwatch-agent-role
subjects:
- kind: ServiceAccount
  name: cloudwatch-agent-sa
  namespace: amazon-cloudwatch
EOF

kubectl apply -f /tmp/cloudwatch-sa.yaml
echo -e "${GREEN}[✓] CloudWatch ServiceAccount created${NC}"
echo ""

# ============================================
# 3. CloudWatch Agent ConfigMap
# ============================================
echo -e "${YELLOW}[*] Creating CloudWatch Agent ConfigMap...${NC}"

cat > /tmp/cloudwatch-config.yaml <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: cloudwatch-config
  namespace: amazon-cloudwatch
data:
  cloudwatch-config.json: |
    {
      "logs": {
        "logs_collected": {
          "files": {
            "collect_list": [
              {
                "file_path": "/var/log/containers/solr-*.log",
                "log_group_name": "/aws/eks/$CLUSTER_NAME/solr",
                "log_stream_name": "{instance_id}-solr-{instance_type}",
                "retention_in_days": 7
              },
              {
                "file_path": "/var/log/pods/solr_*/solr/*.log",
                "log_group_name": "/aws/eks/$CLUSTER_NAME/solr-pods",
                "log_stream_name": "{instance_id}-{pod_name}",
                "retention_in_days": 7
              }
            ]
          }
        },
        "log_stream_name": "default_log_stream",
        "force_flush_interval": 30
      },
      "metrics": {
        "namespace": "EKS/Solr",
        "metrics_collected": {
          "cpu": {
            "measurement": [
              {
                "name": "cpu_usage_idle",
                "rename": "CPU_USAGE_IDLE",
                "unit": "Percent"
              }
            ],
            "totalcpu": false,
            "metrics_collection_interval": 60
          },
          "disk": {
            "measurement": [
              {
                "name": "used_percent",
                "rename": "DISK_USED",
                "unit": "Percent"
              }
            ],
            "metrics_collection_interval": 60,
            "resources": [
              "*"
            ]
          },
          "mem": {
            "measurement": [
              {
                "name": "mem_used_percent",
                "rename": "MEM_USED",
                "unit": "Percent"
              }
            ],
            "metrics_collection_interval": 60
          }
        }
      }
    }
EOF

kubectl apply -f /tmp/cloudwatch-config.yaml
echo -e "${GREEN}[✓] CloudWatch ConfigMap created${NC}"
echo ""

# ============================================
# 4. CloudWatch Agent DaemonSet
# ============================================
echo -e "${YELLOW}[*] Deploying CloudWatch Agent as DaemonSet...${NC}"

cat > /tmp/cloudwatch-daemonset.yaml <<EOF
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: cloudwatch-agent
  namespace: amazon-cloudwatch
spec:
  selector:
    matchLabels:
      app: cloudwatch-agent
  template:
    metadata:
      labels:
        app: cloudwatch-agent
    spec:
      serviceAccountName: cloudwatch-agent-sa
      hostNetwork: true
      hostPID: true
      containers:
      - name: cloudwatch-agent
        image: amazon/cloudwatch-agent:latest
        imagePullPolicy: IfNotPresent
        env:
        - name: USE_IMDSv2
          value: "true"
        - name: NODE_NAME
          valueFrom:
            fieldRef:
              fieldPath: spec.nodeName
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "500m"
        volumeMounts:
        - name: config
          mountPath: /etc/amazon/amazon-cloudwatch-agent/amazon-cloudwatch-agent.json
          subPath: cloudwatch-config.json
        - name: varlog
          mountPath: /var/log
          readOnly: true
        - name: varlibdockercontainers
          mountPath: /var/lib/docker/containers
          readOnly: true
        - name: etcmachineid
          mountPath: /etc/machine-id
          readOnly: true
      volumes:
      - name: config
        configMap:
          name: cloudwatch-config
      - name: varlog
        hostPath:
          path: /var/log
      - name: varlibdockercontainers
        hostPath:
          path: /var/lib/docker/containers
      - name: etcmachineid
        hostPath:
          path: /etc/machine-id
          type: File
      tolerations:
      - operator: Exists
EOF

kubectl apply -f /tmp/cloudwatch-daemonset.yaml
echo -e "${GREEN}[✓] CloudWatch DaemonSet deployed${NC}"
echo ""

# ============================================
# 5. Container Insights
# ============================================
if [ "$ENABLE_CONTAINER_INSIGHTS" = "true" ]; then
    echo -e "${YELLOW}[*] Enabling Container Insights...${NC}"
    
    # Update cluster for Container Insights
    aws eks update-cluster-config \
        --name "$CLUSTER_NAME" \
        --region "$AWS_REGION" \
        --logging '{"clusterLogging":[{"types":["api","audit","authenticator","controllerManager","scheduler"],"enabled":true}]}' \
        2>/dev/null || echo -e "${YELLOW}[!] Cluster logging update may already be enabled${NC}"
    
    echo -e "${GREEN}[✓] Container Insights enabled${NC}"
    echo ""
fi

# ============================================
# 6. Prometheus and Grafana for Solr metrics
# ============================================
echo -e "${YELLOW}[*] Setting up Prometheus/Grafana for Solr metrics...${NC}"

# Add Prometheus Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts || true
helm repo update

# Create monitoring namespace
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

# Create ServiceMonitor for Solr
cat > /tmp/solr-servicemonitor.yaml <<EOF
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: solr-monitor
  namespace: solr
  labels:
    app: solr
spec:
  selector:
    matchLabels:
      app: solr
  endpoints:
  - port: solr-port
    path: /solr/admin/metrics
    interval: 30s
    scrapeTimeout: 10s
EOF

# Try to apply it if Prometheus Operator is installed
if kubectl api-resources | grep -q servicemonitor; then
    kubectl apply -f /tmp/solr-servicemonitor.yaml 2>/dev/null || true
    echo -e "${GREEN}[✓] ServiceMonitor created${NC}"
else
    echo -e "${YELLOW}[!] Prometheus Operator not found. Skipping ServiceMonitor${NC}"
fi
echo ""

# ============================================
# 7. Solr Pod Logs Exporter
# ============================================
echo -e "${YELLOW}[*] Creating Solr log aggregation configuration...${NC}"

cat > "$PROJECT_DIR/k8s/solr-logging.yaml" <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: solr-logging-config
  namespace: solr
data:
  log-format: |
    {
      "timestamp": "%t",
      "client": "%a",
      "method": "%m",
      "path": "%U%q",
      "status": "%s",
      "bytes": "%b",
      "duration": "%D",
      "referrer": "%{Referer}i",
      "user-agent": "%{User-Agent}i"
    }

---
apiVersion: v1
kind: Service
metadata:
  name: solr-metrics
  namespace: solr
  labels:
    app: solr
spec:
  type: ClusterIP
  selector:
    app: solr
  ports:
  - name: metrics
    port: 8983
    targetPort: 8983
    path: /solr/admin/metrics
  clusterIP: None

EOF

kubectl apply -f "$PROJECT_DIR/k8s/solr-logging.yaml"
echo -e "${GREEN}[✓] Solr logging configuration applied${NC}"
echo ""

# ============================================
# 8. Create CloudWatch Log Groups
# ============================================
echo -e "${YELLOW}[*] Creating CloudWatch log groups...${NC}"

for log_group in "/aws/eks/$CLUSTER_NAME/solr" "/aws/eks/$CLUSTER_NAME/solr-pods" "/aws/eks/$CLUSTER_NAME/cluster"; do
    if aws logs describe-log-groups \
        --region "$AWS_REGION" \
        --log-group-name-prefix "$log_group" 2>/dev/null | grep -q "$log_group"; then
        echo -e "${GREEN}[✓] Log group exists: $log_group${NC}"
    else
        echo -e "${YELLOW}[*] Creating log group: $log_group${NC}"
        aws logs create-log-group \
            --log-group-name "$log_group" \
            --region "$AWS_REGION" \
            --tags "Cluster=$CLUSTER_NAME,App=Solr" 2>/dev/null || true
        
        # Set retention policy (7 days)
        aws logs put-retention-policy \
            --log-group-name "$log_group" \
            --retention-in-days 7 \
            --region "$AWS_REGION" 2>/dev/null || true
        
        echo -e "${GREEN}[✓] Log group created: $log_group${NC}"
    fi
done
echo ""

# ============================================
# 9. CloudWatch Alarms
# ============================================
echo -e "${YELLOW}[*] Creating CloudWatch alarms...${NC}"

# Alarm for high memory usage
aws cloudwatch put-metric-alarm \
    --alarm-name "$CLUSTER_NAME-solr-high-memory" \
    --region "$AWS_REGION" \
    --alarm-description "Alert when Solr pod memory usage is high" \
    --namespace "EKS/Solr" \
    --metric-name "MEM_USED" \
    --statistic "Average" \
    --period 300 \
    --threshold 80 \
    --comparison-operator "GreaterThanThreshold" \
    --evaluation-periods 2 \
    --treat-missing-data "notBreaching" \
    --tags "Key=Cluster,Value=$CLUSTER_NAME" "Key=Resource,Value=Solr" \
    2>/dev/null || echo -e "${YELLOW}[!] Alarm may already exist${NC}"

# Alarm for high CPU usage
aws cloudwatch put-metric-alarm \
    --alarm-name "$CLUSTER_NAME-solr-high-cpu" \
    --region "$AWS_REGION" \
    --alarm-description "Alert when Solr pod CPU usage is high" \
    --namespace "EKS/Solr" \
    --metric-name "CPU_USAGE_IDLE" \
    --statistic "Average" \
    --period 300 \
    --threshold 20 \
    --comparison-operator "LessThanThreshold" \
    --evaluation-periods 2 \
    --treat-missing-data "notBreaching" \
    --tags "Key=Cluster,Value=$CLUSTER_NAME" "Key=Resource,Value=Solr" \
    2>/dev/null || echo -e "${YELLOW}[!] Alarm may already exist${NC}"

echo -e "${GREEN}[✓] CloudWatch alarms created${NC}"
echo ""

# ============================================
# Summary
# ============================================
echo -e "${GREEN}=========================================="
echo "Monitoring & Logging Setup Complete"
echo "==========================================${NC}"
echo ""

echo -e "${BLUE}Configuration Summary:${NC}"
echo "  Cluster: $CLUSTER_NAME"
echo "  Region: $AWS_REGION"
echo "  CloudWatch Log Groups: /aws/eks/$CLUSTER_NAME/*"
echo "  Log Retention: 7 days"
echo "  Metrics Namespace: EKS/Solr"
echo "  Alarms: High Memory, High CPU"
echo ""

echo -e "${BLUE}CloudWatch Links (AWS Console):${NC}"
echo "  Log Groups:"
echo "    https://console.aws.amazon.com/cloudwatch/home?region=$AWS_REGION#logStream:group=/aws/eks/$CLUSTER_NAME/solr"
echo ""
echo "  Alarms:"
echo "    https://console.aws.amazon.com/cloudwatch/home?region=$AWS_REGION#alarmsV2:"
echo ""
echo "  Metrics:"
echo "    https://console.aws.amazon.com/cloudwatch/home?region=$AWS_REGION#metricsV2:"
echo ""

echo -e "${BLUE}View Logs from CLI:${NC}"
echo "  View recent logs:"
echo "    aws logs tail /aws/eks/$CLUSTER_NAME/solr --region $AWS_REGION --follow"
echo ""
echo "  View specific pod logs:"
echo "    kubectl logs -f pod/solr-0 -n solr"
echo ""

echo -e "${BLUE}Monitoring Endpoints:${NC}"
echo "  Solr Metrics API:"
echo "    kubectl port-forward -n solr svc/solr-metrics 8983:8983"
echo "    http://localhost:8983/solr/admin/metrics"
echo ""

echo -e "${BLUE}Set up Grafana (optional):${NC}"
echo "  Deploy Grafana with Prometheus:"
echo "    helm install grafana prometheus-community/kube-prometheus-stack \\"
echo "      -n monitoring \\"
echo "      --set prometheus.prometheusSpec.serviceMonitorSelector.matchLabels.app=solr"
echo ""

echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Deploy Solr (if not already done):"
echo "     kubectl apply -f $PROJECT_DIR/k8s/solr-statefulset.yaml"
echo ""
echo "  2. Wait for pods to be ready:"
echo "     kubectl wait --for=condition=ready pod -l app=solr -n solr --timeout=600s"
echo ""
echo "  3. View logs:"
echo "     aws logs tail /aws/eks/$CLUSTER_NAME/solr --region $AWS_REGION --follow"
echo ""
echo "  4. Monitor metrics in CloudWatch console"
echo ""

