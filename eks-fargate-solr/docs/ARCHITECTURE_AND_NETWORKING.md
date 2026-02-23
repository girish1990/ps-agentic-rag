# Architecture & Networking Guide

## High-Level Architecture

### Multi-Tier Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                      AWS Account                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              AWS Region (us-east-1)                     │   │
│  │                                                         │   │
│  │  ┌────────────────────────────────────────────────┐    │   │
│  │  │  VPC (10.0.0.0/16)                             │    │   │
│  │  │                                                │    │   │
│  │  │  ┌────────────┐              ┌────────────┐   │    │   │
│  │  │  │ Public Az1 │              │ Public Az2 │   │    │   │
│  │  │  │ 10.0.1.0   │              │ 10.0.2.0   │   │    │   │
│  │  │  │ ┌────────┐ │              │ ┌────────┐ │   │    │   │
│  │  │  │ │IGW    │ │              │ │IGW    │ │   │    │   │
│  │  │  │ └────────┘ │              │ └────────┘ │   │    │   │
│  │  │  │ ┌────────┐ │              │ ┌────────┐ │   │    │   │
│  │  │  │ │NAT-GW │ │              │ │NAT-GW │ │   │    │   │
│  │  │  │ └────────┘ │              │ └────────┘ │   │    │   │
│  │  │  └────────────┘              └────────────┘   │    │   │
│  │  │                                                │    │   │
│  │  │  ┌────────────┐              ┌────────────┐   │    │   │
│  │  │  │ Private A1 │              │ Private A2 │   │    │   │
│  │  │  │ 10.0.10.0  │              │ 10.0.11.0  │   │    │   │
│  │  │  │ ┌────────┐ │              │ ┌────────┐ │   │    │   │
│  │  │  │ │EKS Pod │ │              │ │EKS Pod │ │   │    │   │
│  │  │  │ │Fargate │ │              │ │Fargate │ │   │    │   │
│  │  │  │ └────────┘ │              │ └────────┘ │   │    │   │
│  │  │  └────────────┘              └────────────┘   │    │   │
│  │  │                                                │    │   │
│  │  │  ┌──────────────────────────────────────┐    │    │   │
│  │  │  │  EKS Cluster & Fargate Profile       │    │    │   │
│  │  │  │  ┌──────────────────────────────┐    │    │    │   │
│  │  │  │  │ Solr StatefulSet             │    │    │    │   │
│  │  │  │  │ ├── Pod: solr-0              │    │    │    │   │
│  │  │  │  │ ├── CPU: 250m-1000m          │    │    │    │   │
│  │  │  │  │ └── RAM: 512Mi-2Gi           │    │    │    │   │
│  │  │  │  └──────────────────────────────┘    │    │    │   │
│  │  │  │  ┌──────────────────────────────┐    │    │    │   │
│  │  │  │  │ EBS Storage                  │    │    │    │   │
│  │  │  │  │ ├── Type: gp3                │    │    │    │   │
│  │  │  │  │ ├── Size: 50Gi               │    │    │    │   │
│  │  │  │  │ ├── IOPS: 3000               │    │    │    │   │
│  │  │  │  │ └── Encrypted: Yes           │    │    │    │   │
│  │  │  │  └──────────────────────────────┘    │    │    │   │
│  │  │  └──────────────────────────────────────┘    │    │   │
│  │  │                                                │    │   │
│  │  └────────────────────────────────────────────────┘    │   │
│  │                                                         │   │
│  │  ┌────────────────────────────────────────────────┐    │   │
│  │  │  Network Load Balancer (NLB)                   │    │   │
│  │  │  ├── Port: 8983                               │    │   │
│  │  │  ├── Protocol: TCP                            │    │   │
│  │  │  ├── Health Check: TCP 8983                   │    │   │
│  │  │  └── Cross-zone: Enabled                      │    │   │
│  │  └────────────────────────────────────────────────┘    │   │
│  │                                                         │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## Network Flow

### 1. External Access Flow

```
Internet
   ↓
---[NLB (Port 8983)]---
   ↓
[Load Balancer Security Group]
   ↓ (allows 0.0.0.0/0:8983)
[Public Subnet Route Table]
   ↓
[NAT Gateway out]
   ↓
[Private Subnet Route Table]
   ↓
[Node Security Group] 
   ↓ (allows 0.0.0.0/0:8983)
[Solr Pod - Port 8983]
```

### 2. Internal Pod-to-Pod Communication

```
Pod 1 (solr-0)
   ↓
[kube-dns]
   ↓
[Service Discovery]
   ↓ (solr:8983 | solr-lb:8983)
[Targeted Pod]
```

## Security Groups Configuration

### Cluster Security Group

**Purpose**: Control traffic to EKS control plane

```
Inbound Rules:
├── HTTPS (443) from 0.0.0.0/0
└── (Can restrict to specific IPs)

Outbound Rules:
└── All traffic to 0.0.0.0/0
```

### Node Security Group (Fargate)

**Purpose**: Control traffic to pods running on Fargate

```
Inbound Rules:
├── TCP 8983 from VPC CIDR (10.0.0.0/16)
│   └── Solr port from within VPC
├── TCP 443 from Cluster SG
│   └── HTTPS for cluster communication
├── TCP 1025-65535 from Node SG (self)
│   └── Node-to-node communication
└── TCP 22 from 0.0.0.0/0 (optional)
    └── SSH access for debugging

Outbound Rules:
└── All traffic to 0.0.0.0/0
    └── Pods can reach external services
```

### Load Balancer Security Group

**Purpose**: Control traffic to NLB

```
Inbound Rules:
├── TCP 8983 from 0.0.0.0/0
│   └── Solr access from internet
└── TCP 443 from 0.0.0.0/0
    └── HTTPS from internet

Outbound Rules:
└── All traffic to Node SG
    └── Forward to backend pods
```

## VPC Architecture

### Subnets Configuration

```
VPC CIDR: 10.0.0.0/16

Public Subnets (for NAT Gateways):
├── PublicSubnet1: 10.0.1.0/24 (AZ-1)
│   ├── NAT Gateway 1
│   └── Internet Gateway
└── PublicSubnet2: 10.0.2.0/24 (AZ-2)
    ├── NAT Gateway 2
    └── Internet Gateway

Private Subnets (for Fargate):
├── PrivateSubnet1: 10.0.10.0/24 (AZ-1)
│   ├── Solr Pods
│   └── Routes through NAT-GW-1
└── PrivateSubnet2: 10.0.11.0/24 (AZ-2)
    ├── Solr Pods
    └── Routes through NAT-GW-2
```

### Route Tables

#### Public Route Table

```
Destination      Target
────────────────────────────
10.0.0.0/16      local
0.0.0.0/0        IGW
```

#### Private Route Tables

**Private Route Table 1**:
```
Destination      Target
────────────────────────────
10.0.0.0/16      local
0.0.0.0/0        NAT-GW-1
```

**Private Route Table 2**:
```
Destination      Target
────────────────────────────
10.0.0.0/16      local
0.0.0.0/0        NAT-GW-2
```

## EKS Cluster Architecture

### Cluster Components

```
EKS Control Plane (Managed by AWS)
├── API Server
├── etcd (encrypted at rest)
├── Scheduler
├── Controller Manager
└── Monitoring & Logging

     ↓ (CloudWatch Logs)

CloudWatch Logs
├── api
├── audit
├── authenticator
├── controllerManager
└── scheduler
```

### Fargate Profile

```
Fargate Profile: solr
├── Namespace: solr
├── Pod Execution Role: FargatePodExecutionRole
│   └── Permissions:
│       ├── ECR access
│       ├── CloudWatch Logs
│       └── EBS volume attachment
└── Subnets: Private 1, Private 2
```

## Storage Architecture

### EBS Volume Attachment

```
Solr Pod (solr-0)
   ↓
[Kubernetes PersistentVolume]
   ├── Name: solr-pv
   ├── Storage: 50Gi
   ├── Reclaim Policy: Retain
   └── Status: Bound
   ↓
[EBS Volume]
   ├── Type: gp3
   ├── Size: 50Gi
   ├── IOPS: 3000
   ├── Throughput: 125 MB/s
   ├── Encryption: AES-256
   ├── Multi-AZ: Available
   └── AZ: us-east-1a
   ↓
[Data Persistence]
   └── /var/solr/data
       ├── solr.xml
       ├── cores/
       └── indexes/
```

### Failure Recovery Flow

```
Normal Operation:
Pod (solr-0) → EBS Volume → Data

Pod Crashes:
1. Pod scheduled for termination
2. Kubernetes detects pod is not ready
3. New pod scheduled in same AZ
4. EBS volume reattached to new pod
5. Data mounted at /var/solr/data
6. Solr starts with existing data

Note: No data loss due to EBS persistence
```

## Networking Deep Dive

### DNS Resolution

```
Internal Name Resolution (CoreDNS):
solr.solr.svc.cluster.local
  ↓
solr.solr.svc
  ↓
solr

Resolves to:
- Headless Service IP (None)
- Pod endpoints: solr-0.solr.solr.svc.cluster.local
```

### Service Discovery

**Headless Service (solr)**:
- Used by StatefulSet
- No cluster IP
- Each pod gets DNS A record
- Pod name: solr-0.solr.solr.svc.cluster.local

**LoadBalancer Service (solr-lb)**:
- Exposes externally via NLB
- Gets external IP (NLB DNS)
- Type: Network Load Balancer
- Handles external traffic

### Traffic Flow Examples

#### Example 1: External Client → Solr

```
Client (Internet)
  ↓ [HTTP GET /solr/]
→ NLB (external-dns.elb.us-east-1.amazonaws.com:8983)
  ↓ [Forward rule for :8983]
→ Load Balancer SG [allows 0.0.0.0/0:8983]
  ↓
→ Private Subnet (route 0.0.0.0/0 → NAT GW)
  ↓
→ Node SG [allows :8983 from 0.0.0.0/0]
  ↓
→ Pod solr-0 (8983)
  ↓
← Response: Solr Admin UI
```

#### Example 2: Pod → Solr Service (Internal)

```
Pod A (in solr namespace)
  ↓ [HTTP GET solr:8983/solr/]
→ kube-dns (10.100.0.10)
  ↓ [Query: solr.solr.svc.cluster.local]
→ Returns endpoint: solr-0.solr.solr.svc.cluster.local (10.0.10.x)
  ↓
→ Pod solr-0 (internal address)
  ↓
← Response: Solr Admin UI
```

#### Example 3: kubectl port-forward

```
Local Machine (MacBook)
  ↓ [HTTP GET localhost:8983]
→ kubectl port-forward (tunnel through API server)
  ↓ [Encrypted tunnel to control plane]
→ EKS Control Plane
  ↓ [Forward to Pod]
→ Pod solr-0:8983
  ↓
← Response
```

## Performance Characteristics

### Network Latency

```
Internal Pod-to-Pod:    < 1ms
Client to LoadBalancer: ~50-100ms (depends on location)
LoadBalancer to Pod:    ~1-5ms
```

### Throughput

```
NLB Capacity:    Typically 1-100 Gbps
EBS gp3 I/O:     Up to 16,000 IOPS (if provisioned)
EBS gp3 Through: 1,000 MB/s (default, up to 4,000)
```

### Connection Limits

```
NLB Max:          ~1M concurrent connections
Pod Max TCP:      ~65K ports per connection
EBS Volume:       No connection limits
```

## Cost Optimization

### Data Transfer Costs

```
Within AZ:        $0.00 (free)
Between AZs:      ~$0.02 per GB
External (out):   ~$0.09 per GB
```

### Best Practices

1. Keep data in same AZ when possible
2. Use NLB for external traffic (vs ALB)
3. Monitor data transfer volumes
4. Use VPC endpoints for AWS services

## Disaster Recovery

### Local Backup Strategy

```
EBS Snapshot
  ├── Point-in-time capture
  ├── Can restore to new volume
  ├── Regional (default)
  └── Can copy to other regions
```

### Multi-AZ Failover

```
AZ-1 Pod Unhealthy
  ↓
Kubernetes Detects Pod Failure
  ↓
Schedules New Pod in AZ-2
  ↓ (if EBS volume is cross-AZ capable)
Reattach Volume to New Pod
  ├── OR
  └── Restore from recent snapshot
  ↓
Service accessible via NLB
```

Note: Current setup has pod affinity to AZ but volume is region-scoped.

---

**Last Updated**: February 2026
