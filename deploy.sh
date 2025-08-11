#!/bin/bash

# K8S Infra Deployment Script
# This script provides easy deployment and removal of the K8S Infra setup

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="$SCRIPT_DIR/ansible"
TEST_DIR="$SCRIPT_DIR/test"

# Function to print usage
usage() {
    echo -e "${BLUE}K8S Infra Deployment Script${NC}"
    echo ""
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  deploy     Deploy K8S Infra with SigNoz integration"
    echo "  remove     Remove K8S Infra deployment"
    echo "  test       Run test suite"
    echo "  status     Show deployment status"
    echo "  help       Show this help message"
    echo ""
    echo "Options:"
    echo "  --signoz-endpoint URL    SigNoz endpoint (default: http://192.168.1.200:4317)"
    echo "  --signoz-protocol PROTO  SigNoz protocol (default: grpc)"
    echo "  --inventory FILE         Ansible inventory file (default: ansible/inventory.yaml)"
    echo "  --verbose                Enable verbose output"
    echo ""
    echo "Examples:"
    echo "  $0 deploy"
    echo "  $0 deploy --signoz-endpoint http://10.0.0.100:4317"
    echo "  $0 test"
    echo "  $0 remove"
}

# Function to check prerequisites
check_prerequisites() {
    echo -e "${YELLOW}Checking prerequisites...${NC}"
    
    # Check if kubectl is available
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}Error: kubectl is not installed or not in PATH${NC}"
        exit 1
    fi
    
    # Check if helm is available
    if ! command -v helm &> /dev/null; then
        echo -e "${RED}Error: helm is not installed or not in PATH${NC}"
        exit 1
    fi
    
    # Check if ansible is available
    if ! command -v ansible-playbook &> /dev/null; then
        echo -e "${RED}Error: ansible-playbook is not installed or not in PATH${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✓ All prerequisites are met${NC}"
}

# Function to deploy
deploy() {
    echo -e "${BLUE}Deploying K8S Infra...${NC}"
    
    # Check prerequisites
    check_prerequisites
    
    # Install Ansible collections
    echo -e "${YELLOW}Installing Ansible collections...${NC}"
    cd "$ANSIBLE_DIR"
    ansible-galaxy collection install -r requirements.txt
    
    # Build ansible-playbook command
    PLAYBOOK_CMD="ansible-playbook -i inventory.yaml up.yaml"
    
    # Add extra vars if provided
    if [ -n "$SIGNOZ_ENDPOINT" ]; then
        PLAYBOOK_CMD="$PLAYBOOK_CMD -e signoz_endpoint=$SIGNOZ_ENDPOINT"
    fi
    
    if [ -n "$SIGNOZ_PROTOCOL" ]; then
        PLAYBOOK_CMD="$PLAYBOOK_CMD -e signoz_protocol=$SIGNOZ_PROTOCOL"
    fi
    
    if [ "$VERBOSE" = "true" ]; then
        PLAYBOOK_CMD="$PLAYBOOK_CMD -vvv"
    fi
    
    # Run deployment
    echo -e "${YELLOW}Running deployment...${NC}"
    echo "Command: $PLAYBOOK_CMD"
    eval "$PLAYBOOK_CMD"
    
    echo -e "${GREEN}✓ Deployment completed successfully!${NC}"
}

# Function to remove
remove() {
    echo -e "${BLUE}Removing K8S Infra...${NC}"
    
    # Check prerequisites
    check_prerequisites
    
    # Build ansible-playbook command
    PLAYBOOK_CMD="ansible-playbook -i inventory.yaml down.yaml"
    
    if [ "$VERBOSE" = "true" ]; then
        PLAYBOOK_CMD="$PLAYBOOK_CMD -vvv"
    fi
    
    # Run removal
    echo -e "${YELLOW}Running removal...${NC}"
    echo "Command: $PLAYBOOK_CMD"
    cd "$ANSIBLE_DIR"
    eval "$PLAYBOOK_CMD"
    
    echo -e "${GREEN}✓ Removal completed successfully!${NC}"
}

# Function to test
test() {
    echo -e "${BLUE}Running test suite...${NC}"
    
    if [ -f "$TEST_DIR/test-setup.sh" ]; then
        chmod +x "$TEST_DIR/test-setup.sh"
        "$TEST_DIR/test-setup.sh"
    else
        echo -e "${RED}Error: Test script not found${NC}"
        exit 1
    fi
}

# Function to show status
status() {
    echo -e "${BLUE}Checking deployment status...${NC}"
    
    # Check if kubectl is available
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}Error: kubectl is not available${NC}"
        exit 1
    fi
    
    echo -e "${YELLOW}Namespace status:${NC}"
    kubectl get namespace k8s-infra 2>/dev/null || echo -e "${RED}Namespace k8s-infra not found${NC}"
    
    echo -e "${YELLOW}Pod status:${NC}"
    kubectl get pods -n k8s-infra 2>/dev/null || echo -e "${RED}No pods found in k8s-infra namespace${NC}"
    
    echo -e "${YELLOW}Service status:${NC}"
    kubectl get services -n k8s-infra 2>/dev/null || echo -e "${RED}No services found in k8s-infra namespace${NC}"
    
    echo -e "${YELLOW}Helm releases:${NC}"
    helm list -n k8s-infra 2>/dev/null || echo -e "${RED}No Helm releases found in k8s-infra namespace${NC}"
}

# Parse command line arguments
COMMAND=""
SIGNOZ_ENDPOINT=""
SIGNOZ_PROTOCOL=""
INVENTORY_FILE=""
VERBOSE="false"

while [[ $# -gt 0 ]]; do
    case $1 in
        deploy|remove|test|status|help)
            COMMAND="$1"
            shift
            ;;
        --signoz-endpoint)
            SIGNOZ_ENDPOINT="$2"
            shift 2
            ;;
        --signoz-protocol)
            SIGNOZ_PROTOCOL="$2"
            shift 2
            ;;
        --inventory)
            INVENTORY_FILE="$2"
            shift 2
            ;;
        --verbose)
            VERBOSE="true"
            shift
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            exit 1
            ;;
    esac
done

# Set default inventory file if not provided
if [ -z "$INVENTORY_FILE" ]; then
    INVENTORY_FILE="$ANSIBLE_DIR/inventory.yaml"
fi

# Validate inventory file exists
if [ ! -f "$INVENTORY_FILE" ]; then
    echo -e "${RED}Error: Inventory file not found: $INVENTORY_FILE${NC}"
    exit 1
fi

# Execute command
case $COMMAND in
    deploy)
        deploy
        ;;
    remove)
        remove
        ;;
    test)
        test
        ;;
    status)
        status
        ;;
    help|"")
        usage
        ;;
    *)
        echo -e "${RED}Unknown command: $COMMAND${NC}"
        usage
        exit 1
        ;;
esac
