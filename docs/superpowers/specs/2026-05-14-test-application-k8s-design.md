# Test Application Running on Kubernetes - Design Document

## Context
The user wants to test an ExpressCart application that is deployed on Kubernetes. The application is already set up with Kubernetes manifests in the `k8s/` directory, including deployments for expresscart (Node.js app on port 1111), nginx (reverse proxy on port 8080), and mongodb. The user has specified they want to:
1. Expose the nginx service on port 8080 for browser access
2. Run unit/integration tests (AVA test suite) against the Kubernetes deployment

## Architecture & Components
The solution involves creating a script that automates the process of:
1. Setting up port-forwarding from the Kubernetes nginx service to localhost:8080
2. Waiting for the service to be ready and accessible
3. Running the AVA test suite (npm test) against the forwarded service
4. Properly cleaning up the port-forwarding process when tests complete

## Data Flow
1. The script initiates `kubectl port-forward svc/expresscart-nginx 8080:8080` in the background
2. It waits for the service to become accessible at http://localhost:8080/
3. The AVA test suite runs, making HTTP requests to localhost:8080/
4. Tests use the existing test/helper.js which connects to the MongoDB instance in the cluster
5. Upon test completion (success or failure), the port-forwarding process is terminated

## Implementation Approach
**Recommended Approach**: Automated script that handles the entire process
- **Pros**: 
  - Simple and repeatable
  - Automatic cleanup of resources
  - Handles waiting for service readiness
  - Provides clear output and exit codes
- **Cons**:
  - Requires creating a new script file

## Files to Create/Modify
1. New script: `test-k8s.sh` (or similar) in the project root
2. No modifications to existing files required (leverages existing test infrastructure)

## Verification
To verify the changes work correctly:
1. Ensure Kubernetes cluster is running and expresscart-demo namespace is deployed
2. Run the test script: `./test-k8s.sh`
3. Verify that:
   - Port-forwarding is established
   - AVA tests execute successfully
   - Results are displayed in terminal
   - Port-forwarding is cleaned up after completion
4. Optionally, verify test results match expected outcomes from the test suite

## Dependencies
- kubectl must be installed and configured to access the cluster
- The expresscart-demo namespace must be deployed with all services
- MongoDB must be accessible from within the test pods (already configured in test/helper.js)