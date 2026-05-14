#!/bin/bash
# test-k8s.sh - Automate testing of ExpressCart on Kubernetes

set -euo pipefail

# Configuration
NAMESPACE="expresscart-demo"
SERVICE="expresscart-nginx"
LOCAL_PORT=8080
TARGET_PORT=8080
TIMEOUT=60

echo "Starting Kubernetes test automation for ExpressCart"
echo "Namespace: $NAMESPACE"
echo "Service: $SERVICE"
echo "Port forwarding: localhost:$LOCAL_PORT -> $SERVICE:$TARGET_PORT"

# Function to cleanup port-forward on exit
cleanup() {
    echo "Cleaning up port-forward..."
    if [[ -n "${PORT_FORWARD_PID:-}" ]]; then
        kill "$PORT_FORWARD_PID" 2>/dev/null || true
        wait "$PORT_FORWARD_PID" 2>/dev/null || true
    fi
}

# Trap EXIT signal to ensure cleanup
trap cleanup EXIT

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl not found. Please install kubectl and configure it to access your cluster."
    exit 1
fi

# Check if the namespace and service exist
echo "Checking if namespace '$NAMESPACE' and service '$SERVICE' exist..."
if ! kubectl get namespace "$NAMESPACE" &> /dev/null; then
    echo "Error: Namespace '$NAMESPACE' not found. Please ensure the expresscart-demo namespace is deployed."
    exit 1
fi

if ! kubectl get service -n "$NAMESPACE" "$SERVICE" &> /dev/null; then
    echo "Error: Service '$SERVICE' not found in namespace '$NAMESPACE'. Please ensure the expresscart deployment is applied."
    exit 1
fi

# Start port-forwarding in background
echo "Starting port-forward..."
kubectl port-forward -n "$NAMESPACE" svc/"$SERVICE" "$LOCAL_PORT:$TARGET_PORT" &
PORT_FORWARD_PID=$!

# Wait for port-forward to be ready
echo "Waiting for service to be ready on localhost:$LOCAL_PORT..."
for i in $(seq 1 $TIMEOUT); do
    if curl -s http://localhost:$LOCAL_PORT/ > /dev/null; then
        echo "Service is ready!"
        break
    fi
    if [[ $i -eq $TIMEOUT ]]; then
        echo "Error: Service did not become ready within $TIMEOUT seconds"
        exit 1
    fi
    sleep 1
done

# Run the AVA test suite
echo "Running AVA test suite..."
npm test
TEST_RESULT=$?

# The cleanup function will run automatically via trap on EXIT
echo "Test execution completed with exit code: $TEST_RESULT"
exit $TEST_RESULT