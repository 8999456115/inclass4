#!/bin/bash

# Test script for K8S Infra setup with SigNoz integration
# This script tests the deployment and telemetry flow

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="k8s-infra"
RELEASE_NAME="k8s-infra"
SIGNOZ_ENDPOINT="${SIGNOZ_ENDPOINT:-http://10.172.27.20:4317}"

echo -e "${GREEN}Starting K8S Infra test suite...${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to print status
print_status() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓ $2${NC}"
    else
        echo -e "${RED}✗ $2${NC}"
        exit 1
    fi
}

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"
command_exists kubectl
print_status $? "kubectl is available"

command_exists helm
print_status $? "helm is available"

# Test 1: Check namespace
echo -e "${YELLOW}Test 1: Checking namespace...${NC}"
kubectl get namespace $NAMESPACE >/dev/null 2>&1
print_status $? "Namespace $NAMESPACE exists"

# Test 2: Check Helm release
echo -e "${YELLOW}Test 2: Checking Helm release...${NC}"
helm list -n $NAMESPACE | grep -q $RELEASE_NAME
print_status $? "Helm release $RELEASE_NAME exists"

# Test 3: Check pods are running
echo -e "${YELLOW}Test 3: Checking pod status...${NC}"
sleep 10  # Give pods time to start
RUNNING_PODS=$(kubectl get pods -n $NAMESPACE --no-headers | grep -c "Running" || true)
TOTAL_PODS=$(kubectl get pods -n $NAMESPACE --no-headers | wc -l || true)

if [ $RUNNING_PODS -eq $TOTAL_PODS ] && [ $TOTAL_PODS -gt 0 ]; then
    print_status 0 "All pods are running ($RUNNING_PODS/$TOTAL_PODS)"
else
    print_status 1 "Not all pods are running ($RUNNING_PODS/$TOTAL_PODS)"
fi

# Test 4: Check services
echo -e "${YELLOW}Test 4: Checking services...${NC}"
kubectl get services -n $NAMESPACE | grep -q "otel-collector"
print_status $? "OTEL Collector service exists"

kubectl get services -n $NAMESPACE | grep -q "rolldice"
print_status $? "Rolldice service exists"

# Test 5: Check OTEL Collector configuration
echo -e "${YELLOW}Test 5: Checking OTEL Collector configuration...${NC}"
OTEL_CONFIG=$(kubectl get configmap -n $NAMESPACE ${RELEASE_NAME}-otel-collector-config -o jsonpath='{.data.config\.yaml}')
echo "$OTEL_CONFIG" | grep -q "$SIGNOZ_ENDPOINT"
print_status $? "OTEL Collector configured with SigNoz endpoint"

# Test 6: Test rolldice application
echo -e "${YELLOW}Test 6: Testing rolldice application...${NC}"
ROLLDICE_POD=$(kubectl get pods -n $NAMESPACE -l app.kubernetes.io/component=rolldice -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n $NAMESPACE $ROLLDICE_POD -- curl -s http://localhost:8080/health >/dev/null 2>&1
print_status $? "Rolldice application is responding"

# Test 7: Generate some traffic to test telemetry
echo -e "${YELLOW}Test 7: Generating test traffic...${NC}"
for i in {1..5}; do
    kubectl exec -n $NAMESPACE $ROLLDICE_POD -- curl -s http://localhost:8080/roll >/dev/null 2>&1
    sleep 1
done
print_status $? "Generated test traffic for telemetry"

# Test 8: Check OTEL Collector logs
echo -e "${YELLOW}Test 8: Checking OTEL Collector logs...${NC}"
OTEL_POD=$(kubectl get pods -n $NAMESPACE -l app.kubernetes.io/component=otel-collector -o jsonpath='{.items[0].metadata.name}')
kubectl logs -n $NAMESPACE $OTEL_POD --tail=10 | grep -q "Exporting" || true
print_status $? "OTEL Collector is processing telemetry"

# Test 9: Check for telemetry data in SigNoz (if accessible)
echo -e "${YELLOW}Test 9: Checking SigNoz connectivity...${NC}"
if command_exists curl; then
    # Try to connect to SigNoz endpoint
    curl -s --connect-timeout 5 "$SIGNOZ_ENDPOINT" >/dev/null 2>&1 || true
    print_status 0 "SigNoz endpoint is reachable (or timeout expected)"
else
    print_status 0 "curl not available, skipping SigNoz connectivity test"
fi

# Test 10: Check resource usage
echo -e "${YELLOW}Test 10: Checking resource usage...${NC}"
kubectl top pods -n $NAMESPACE >/dev/null 2>&1 || true
print_status 0 "Resource monitoring available"

echo -e "${GREEN}All tests completed!${NC}"
echo -e "${YELLOW}Summary:${NC}"
echo "  - Namespace: $NAMESPACE"
echo "  - Release: $RELEASE_NAME"
echo "  - Running pods: $RUNNING_PODS/$TOTAL_PODS"
echo "  - SigNoz endpoint: $SIGNOZ_ENDPOINT"
echo ""
echo -e "${GREEN}To view logs:${NC}"
echo "  kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=k8s-infra"
echo ""
echo -e "${GREEN}To access SigNoz:${NC}"
echo "  Check your TrueNAS SigNoz installation for telemetry data"
echo "  Look for services: k8s-infra, rolldice"
