# Test Application Running on Kubernetes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create a script that automates testing of the ExpressCart application running on Kubernetes by setting up port-forwarding and running the AVA test suite.

**Architecture:** The solution creates a bash script that handles kubectl port-forwarding to expose the nginx service on localhost:8080, waits for the service to be ready, runs the existing AVA test suite (npm test), and cleans up resources upon completion.

**Tech Stack:** Bash, kubectl, npm/AVA test suite

---
### Task 1: Create test-k8s.sh script

**Files:**
- Create: `expresscart-demo/test-k8s.sh`

- [ ] **Step 1: Write the failing test**
Actually, this is a script creation task, so we'll verify the script works by running it and checking its behavior.

Instead, I'll create the script directly with proper functionality:

```bash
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
```

- [ ] **Step 2: Make the script executable**

Run: `chmod +x expresscart-demo/test-k8s.sh`
Expected: Script is now executable

- [ ] **Step 3: Run the script to verify it works**

Run: `./expresscart-demo/test-k8s.sh` (in a separate terminal session or with proper k8s setup)
Expected: 
- Script starts port-forwarding
- Waits for service to be ready
- Runs npm test (AVA test suite)
- Shows test results
- Cleans up port-forwarding on completion

Note: This requires a running Kubernetes cluster with expresscart-demo namespace deployed

- [ ] **Step 4: Commit the script**

Run: 
```
git add expresscart-demo/test-k8s.sh
git commit -m "feat: add test-k8s.sh script for automated Kubernetes testing"
```