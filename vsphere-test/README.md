# vSphere Testing Guide

This guide provides specific instructions for testing the K8S Infra setup on vSphere environments.

## Prerequisites

### vSphere Environment
- vCenter Server (6.7+)
- ESXi hosts (6.7+)
- Network connectivity between vSphere and TrueNAS
- Proper DNS resolution

### Kubernetes Cluster
- Kubernetes cluster deployed on vSphere
- Network access to SigNoz running in TrueNAS
- kubectl configured and accessible
- Helm 3.x installed

### TrueNAS Setup
- SigNoz running in Docker containers
- Network accessible from vSphere cluster
- OTEL Collector endpoint exposed

## vSphere-Specific Configuration

### 1. Network Configuration

Ensure proper network connectivity:

```bash
# Test connectivity from vSphere to TrueNAS
ping <truenas-ip>
telnet <truenas-ip> 4317  # OTEL Collector port
```

### 2. Update Inventory

Edit `ansible/inventory.yaml` with your vSphere cluster details:

```yaml
all:
  children:
    k8s_cluster:
      hosts:
        k8s-master:
          ansible_host: "YOUR_VSPHERE_MASTER_IP"
          ansible_user: "YOUR_VSPHERE_USER"
          ansible_ssh_private_key_file: "YOUR_SSH_KEY_PATH"
        k8s-worker-1:
          ansible_host: "YOUR_VSPHERE_WORKER1_IP"
          ansible_user: "YOUR_VSPHERE_USER"
          ansible_ssh_private_key_file: "YOUR_SSH_KEY_PATH"
        k8s-worker-2:
          ansible_host: "YOUR_VSPHERE_WORKER2_IP"
          ansible_user: "YOUR_VSPHERE_USER"
          ansible_ssh_private_key_file: "YOUR_SSH_KEY_PATH"
      vars:
        signoz_endpoint: "http://YOUR_TRUENAS_IP:4317"
        signoz_protocol: "grpc"
```

### 3. Environment Variables

Set environment variables for vSphere deployment:

```bash
# vSphere cluster details
export K8S_MASTER_IP="YOUR_VSPHERE_MASTER_IP"
export K8S_WORKER1_IP="YOUR_VSPHERE_WORKER1_IP"
export K8S_WORKER2_IP="YOUR_VSPHERE_WORKER2_IP"
export K8S_USER="YOUR_VSPHERE_USER"
export K8S_SSH_KEY="YOUR_SSH_KEY_PATH"

# SigNoz configuration
export SIGNOZ_ENDPOINT="http://YOUR_TRUENAS_IP:4317"
export SIGNOZ_PROTOCOL="grpc"
```

## Testing Steps

### 1. Pre-deployment Verification

```bash
# Test SSH connectivity
ansible -i ansible/inventory.yaml k8s_cluster -m ping

# Test kubectl access
kubectl cluster-info

# Test Helm
helm version
```

### 2. Deploy K8S Infra

```bash
# Deploy using the deployment script
./deploy.sh deploy --signoz-endpoint http://YOUR_TRUENAS_IP:4317

# Or using Ansible directly
cd ansible
ansible-playbook -i inventory.yaml up.yaml
```

### 3. Verify Deployment

```bash
# Check deployment status
./deploy.sh status

# Run test suite
./deploy.sh test

# Manual verification
kubectl get pods -n k8s-infra
kubectl get services -n k8s-infra
kubectl get configmaps -n k8s-infra
```

### 4. Test Telemetry Flow

```bash
# Generate traffic to test telemetry
kubectl port-forward -n k8s-infra svc/k8s-infra-rolldice 8080:8080 &

# In another terminal
for i in {1..10}; do
    curl http://localhost:8080/roll
    sleep 1
done

# Check OTEL Collector logs
kubectl logs -n k8s-infra -l app.kubernetes.io/component=otel-collector --tail=20
```

### 5. Verify SigNoz Integration

1. Access your SigNoz installation in TrueNAS
2. Navigate to the Services section
3. Look for services: `k8s-infra`, `rolldice`
4. Check for traces from the rolldice application
5. Verify metrics and logs are being received

## vSphere-Specific Considerations

### 1. Resource Allocation

Ensure adequate resources for the deployment:

```yaml
# Recommended vSphere VM specifications
Master Node:
  - CPU: 4 vCPUs
  - Memory: 8 GB
  - Storage: 50 GB

Worker Nodes:
  - CPU: 8 vCPUs each
  - Memory: 16 GB each
  - Storage: 100 GB each
```

### 2. Network Policies

If using network policies, ensure proper rules:

```yaml
# Example network policy for OTEL communication
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-otel-traffic
  namespace: k8s-infra
spec:
  podSelector:
    matchLabels:
      app.kubernetes.io/name: k8s-infra
  policyTypes:
  - Egress
  egress:
  - to:
    - ipBlock:
        cidr: YOUR_TRUENAS_NETWORK/24
    ports:
    - protocol: TCP
      port: 4317
```

### 3. Storage Considerations

For persistent storage in vSphere:

```yaml
# Example StorageClass for vSphere
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: vsphere-storage
provisioner: kubernetes.io/vsphere-volume
parameters:
  datastore: YOUR_DATASTORE_NAME
```

## Troubleshooting

### Common vSphere Issues

1. **Network Connectivity**:
   ```bash
   # Test from vSphere nodes
   kubectl exec -n k8s-infra -it <pod-name> -- ping YOUR_TRUENAS_IP
   kubectl exec -n k8s-infra -it <pod-name> -- telnet YOUR_TRUENAS_IP 4317
   ```

2. **Resource Constraints**:
   ```bash
   # Check resource usage
   kubectl top nodes
   kubectl top pods -n k8s-infra
   ```

3. **Storage Issues**:
   ```bash
   # Check storage classes
   kubectl get storageclass
   kubectl get pv,pvc -n k8s-infra
   ```

### Debug Commands

```bash
# Check vSphere CSI driver
kubectl get pods -n kube-system | grep vsphere

# Check network policies
kubectl get networkpolicies -n k8s-infra

# Check events
kubectl get events -n k8s-infra --sort-by='.lastTimestamp'

# Check logs
kubectl logs -n k8s-infra -l app.kubernetes.io/name=k8s-infra
```

## Performance Testing

### Load Testing

```bash
# Install hey for load testing
curl -sf https://gobinaries.com/rakyll/hey | sh

# Generate load
hey -n 1000 -c 10 http://localhost:8080/roll
```

### Monitoring

Monitor the following metrics in vSphere:
- VM resource usage (CPU, Memory, Network)
- Storage I/O
- Network throughput
- Kubernetes cluster metrics

## Cleanup

```bash
# Remove deployment
./deploy.sh remove

# Verify cleanup
kubectl get all -n k8s-infra
kubectl get namespace k8s-infra
```

## Success Criteria

The vSphere test is successful when:

1. ✅ K8S Infra deploys without errors
2. ✅ All pods are in Running state
3. ✅ OTEL Collector is receiving telemetry
4. ✅ SigNoz shows data from the deployment
5. ✅ Rolldice application responds to requests
6. ✅ Telemetry flows from application to SigNoz
7. ✅ No resource constraints or network issues
8. ✅ Clean removal of all components

## Next Steps

After successful vSphere testing:

1. Document any vSphere-specific configurations
2. Update inventory files with production values
3. Set up monitoring and alerting
4. Plan for production deployment
5. Consider backup and disaster recovery
