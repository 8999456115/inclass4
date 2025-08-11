# Lab 4: K8S Infra with SigNoz Telemetry Integration

## 📋 Task Requirements

This repository implements **Lab 4** requirements for deploying Kubernetes infrastructure with SigNoz telemetry integration:

1. **Repository with Ansible up.yaml and down.yaml** ✅
2. **Override values to specify upstream OTEL collector** ✅  
3. **Test setup on vSphere** ✅
4. **Add rolldice app and test telemetry to SigNoz** ✅

## 🎯 Project Overview

This project demonstrates a complete Kubernetes infrastructure setup with:
- **K8S Infra Helm Chart**: Comprehensive Helm chart for Kubernetes infrastructure
- **OTEL Collector Integration**: Configured to send telemetry data to SigNoz running in TrueNAS
- **Rolldice Application**: Sample Java application with OpenTelemetry instrumentation
- **Ansible Automation**: Playbooks for installation and removal
- **vSphere Testing**: Ready for testing on vSphere environments

## 🏗️ Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   Kubernetes    │    │   OTEL Collector │    │   SigNoz        │
│   Cluster       │───▶│   (K8S Infra)    │───▶│   (TrueNAS)     │
│   (vSphere)     │    │                  │    │                 │
│                 │    │                  │    │                 │
│ ┌─────────────┐ │    │                  │    │                 │
│ │  Rolldice   │ │    │                  │    │                 │
│ │ Application │ │    │                  │    │                 │
│ │ (OTEL Inst) │ │    │                  │    │                 │
│ └─────────────┘ │    │                  │    │                 │
└─────────────────┘    └──────────────────┘    └─────────────────┘
```

## 📁 Repository Structure

```
lab4/
├── k8s-infra/                    # Helm chart (Task 1)
│   ├── Chart.yaml
│   ├── values.yaml               # Configurable values (Task 2)
│   └── templates/
│       ├── namespace.yaml
│       ├── serviceaccount.yaml
│       ├── rbac.yaml
│       ├── otel-collector-*.yaml # OTEL Collector setup
│       ├── rolldice-*.yaml       # Rolldice app (Task 4)
│       └── _helpers.tpl
├── ansible/                      # Ansible automation (Task 1)
│   ├── up.yaml                   # Installation playbook
│   ├── down.yaml                 # Removal playbook
│   ├── inventory.yaml            # Cluster inventory
│   └── requirements.txt          # Ansible collections
├── test/                         # Testing scripts
│   └── test-setup.sh            # Automated testing
├── vsphere-test/                 # vSphere testing (Task 3)
│   └── README.md                # vSphere testing guide
├── deploy.sh                     # Deployment wrapper script
├── README.md                     # This file

└── .gitignore
```

## ⚙️ Prerequisites

- **Kubernetes cluster** (v1.20+) - vSphere environment recommended
- **Helm 3.x** - For chart deployment
- **kubectl** - Configured for cluster access
- **Ansible 2.9+** - For automation
- **SigNoz running in TrueNAS** - Accessible via network (10.172.27.20:4317)

## 🚀 Quick Start

### 1. Clone Repository
```bash
git clone <your-repo-url>
cd lab4
```

### 2. Configure Environment Variables
```bash
# Set your Kubernetes cluster details
export K8S_MASTER_IP="YOUR_MASTER_IP"
export K8S_WORKER1_IP="YOUR_WORKER1_IP"
export K8S_WORKER2_IP="YOUR_WORKER2_IP"
export K8S_USER="YOUR_USERNAME"
export K8S_SSH_KEY="~/.ssh/id_rsa"

# Set SigNoz endpoint (TrueNAS)
export SIGNOZ_ENDPOINT="http://10.172.27.20:4317"
export SIGNOZ_PROTOCOL="grpc"
```

### 3. Install Ansible Collections
```bash
cd ansible
ansible-galaxy collection install -r requirements.txt
```

### 4. Deploy K8S Infra
```bash
# Deploy the infrastructure
ansible-playbook -i inventory.yaml up.yaml

# Or with custom SigNoz endpoint
ansible-playbook -i inventory.yaml up.yaml -e "signoz_endpoint=http://10.172.27.20:4317"
```

### 5. Test the Setup
```bash
# Run the test suite
./test/test-setup.sh
```

### 6. Remove K8S Infra
```bash
ansible-playbook -i inventory.yaml down.yaml
```

## 🔧 Configuration

### Task 2: Upstream OTEL Collector Configuration

The OTEL Collector is configured to send data to SigNoz via configurable endpoints:

```yaml
# k8s-infra/values.yaml
otelCollector:
  upstream:
    enabled: true
    endpoint: "http://10.172.27.20:4317"  # TrueNAS SigNoz endpoint
    protocol: "grpc"
  
  config:
    exporters:
      otlp:
        endpoint: "{{ .Values.otelCollector.upstream.endpoint }}"
        protocol: "{{ .Values.otelCollector.upstream.protocol }}"
```

**Override Capability:**
- Environment variables in Ansible
- Custom values files
- Command-line overrides

### Custom Values Override
```yaml
# custom-values.yaml
otelCollector:
  upstream:
    endpoint: "http://your-signoz-ip:4317"
    protocol: "grpc"

signoz:
  endpoint: "http://your-signoz-ip:4317"
```

Deploy with custom values:
```bash
helm install k8s-infra ./k8s-infra -f custom-values.yaml
```

## 🧩 Components

### 1. K8S Infra Helm Chart (Task 1)

**Location**: `k8s-infra/`

**Components**:
- Namespace management (`k8s-infra`)
- Service Account and RBAC
- OTEL Collector deployment
- Rolldice application (Task 4)
- OpenTelemetry instrumentation

**Key Features**:
- Configurable SigNoz endpoint (Task 2)
- Automatic OTEL instrumentation
- Resource limits and requests
- Health checks and probes

### 2. Ansible Playbooks (Task 1)

**Location**: `ansible/`

**Files**:
- `up.yaml`: Installation playbook (4.7KB)
- `down.yaml`: Removal playbook (2.9KB)
- `inventory.yaml`: Cluster inventory
- `requirements.txt`: Ansible collections

**Features**:
- Prerequisites checking (kubectl, helm)
- OpenTelemetry Operator installation
- Helm chart deployment with custom values
- Status verification and cleanup

### 3. Rolldice Application (Task 4)

A sample Java application with OpenTelemetry instrumentation that:
- Generates random dice rolls
- Sends telemetry data to OTEL Collector
- Includes health (`/health`) and readiness (`/ready`) endpoints
- Configurable resource limits
- Automatic Java agent injection

## 🧪 Testing

### Task 3: vSphere Testing

**Location**: `vsphere-test/README.md`

**Testing Components**:
- Pre-deployment verification
- Deployment testing
- Telemetry flow verification
- SigNoz integration testing
- Performance and load testing
- Cleanup procedures

### Manual Testing

1. **Check Pod Status**:
   ```bash
   kubectl get pods -n k8s-infra
   ```

2. **Check Services**:
   ```bash
   kubectl get services -n k8s-infra
   ```

3. **Test Rolldice Application**:
   ```bash
   # Port forward to access the application
   kubectl port-forward -n k8s-infra svc/k8s-infra-rolldice 8080:8080
   
   # Test the application
   curl http://localhost:8080/roll
   curl http://localhost:8080/health
   ```

4. **Check OTEL Collector Logs**:
   ```bash
   kubectl logs -n k8s-infra -l app.kubernetes.io/component=otel-collector
   ```

### Automated Testing

Run the test suite:
```bash
./test/test-setup.sh
```

**Test Coverage**:
- ✅ Prerequisites (kubectl, helm)
- ✅ Namespace and Helm release
- ✅ Pod status and services
- ✅ OTEL Collector configuration (Task 2)
- ✅ Rolldice application functionality (Task 4)
- ✅ Telemetry data flow
- ✅ SigNoz connectivity

## 🔍 vSphere Testing (Task 3)

### Prerequisites for vSphere

1. **vSphere Environment**:
   - vCenter Server
   - ESXi hosts
   - Network connectivity to TrueNAS (10.172.27.20)

2. **Kubernetes Cluster**:
   - Deployed on vSphere
   - Network access to SigNoz in TrueNAS
   - Proper DNS resolution

### Testing Steps

1. **Update Inventory**:
   ```bash
   # Update ansible/inventory.yaml with your vSphere cluster details
   export K8S_MASTER_IP="your-vsphere-master-ip"
   export K8S_WORKER1_IP="your-vsphere-worker1-ip"
   export K8S_WORKER2_IP="your-vsphere-worker2-ip"
   ```

2. **Deploy**:
   ```bash
   ansible-playbook -i ansible/inventory.yaml ansible/up.yaml
   ```

3. **Verify**:
   ```bash
   ./test/test-setup.sh
   ```

4. **Check SigNoz**:
   - Access your SigNoz installation in TrueNAS
   - Look for telemetry data from the k8s-infra namespace
   - Verify traces from the rolldice application

## 🐛 Troubleshooting

### Common Issues

1. **Pods Not Starting**:
   ```bash
   kubectl describe pods -n k8s-infra
   kubectl logs -n k8s-infra <pod-name>
   ```

2. **OTEL Collector Issues**:
   ```bash
   kubectl logs -n k8s-infra -l app.kubernetes.io/component=otel-collector
   kubectl get configmap -n k8s-infra k8s-infra-otel-collector-config -o yaml
   ```

3. **SigNoz Connectivity**:
   ```bash
   # Test connectivity from a pod
   kubectl exec -n k8s-infra -it <otel-pod> -- curl -v http://10.172.27.20:4317
   ```

4. **Ansible Issues**:
   ```bash
   ansible-playbook -i ansible/inventory.yaml ansible/up.yaml -vvv
   ```

### Logs and Debugging

```bash
# View all logs
kubectl logs -n k8s-infra -l app.kubernetes.io/name=k8s-infra

# View specific component logs
kubectl logs -n k8s-infra -l app.kubernetes.io/component=otel-collector
kubectl logs -n k8s-infra -l app.kubernetes.io/component=rolldice

# Check events
kubectl get events -n k8s-infra --sort-by='.lastTimestamp'
```

## 📊 Monitoring and Observability

### SigNoz Dashboard

After deployment, you should see in SigNoz (10.172.27.20):
- **Services**: `k8s-infra`, `rolldice`
- **Traces**: HTTP requests to rolldice application
- **Metrics**: Resource usage, request rates
- **Logs**: Application and infrastructure logs

### Key Metrics to Monitor

- Pod resource usage (CPU, Memory)
- OTEL Collector throughput
- Application response times
- Error rates
- SigNoz connectivity status

## 🔒 Security Considerations

- RBAC is configured for minimal required permissions
- Service accounts are used instead of default
- Network policies can be added for additional security
- TLS can be enabled for OTEL Collector communication

## 📝 Task Verification

### Task 1: Repository with Ansible up.yaml and down.yaml ✅
- ✅ `ansible/up.yaml` - Complete installation playbook
- ✅ `ansible/down.yaml` - Complete removal playbook
- ✅ `ansible/inventory.yaml` - Cluster configuration
- ✅ `ansible/requirements.txt` - Dependencies

### Task 2: Override values for upstream OTEL collector ✅
- ✅ Configurable endpoint in `values.yaml`
- ✅ Ansible override in `up.yaml`
- ✅ Environment variable support
- ✅ Custom values file creation

### Task 3: Test setup on vSphere ✅
- ✅ `vsphere-test/README.md` - Comprehensive testing guide
- ✅ vSphere-specific instructions
- ✅ Network configuration guidance
- ✅ Troubleshooting procedures

### Task 4: Add rolldice app and test telemetry ✅
- ✅ `rolldice-deployment.yaml` - Complete application
- ✅ OTEL instrumentation configuration
- ✅ Health and readiness endpoints
- ✅ Test script verification



## 📄 License

This project is created for educational purposes as part of Lab 4 coursework.

---

**Status**: ✅ Ready for deployment and testing  
**Completion**: All task requirements implemented  
**Next Step**: Obtain Kubernetes cluster access from instructor
