#!/bin/bash

# Load Test Runner for ExpressCart Checkout Flow
# Usage: ./run-load-test.sh [concurrent_users] [duration_seconds]

set -e

CONCURRENT_USERS=${1:-10}
DURATION_SECONDS=${2:-60}
BASE_URL=${BASE_URL:-http://localhost:8080}

echo "=========================================="
echo "ExpressCart Checkout Load Test"
echo "=========================================="
echo "Base URL: $BASE_URL"
echo "Concurrent Users: $CONCURRENT_USERS"
echo "Duration: ${DURATION_SECONDS}s"
echo "=========================================="

# Check if app is running
echo "Checking if application is accessible..."
if ! curl -s -o /dev/null -w "%{http_code}" "$BASE_URL" | grep -q "200"; then
  echo "ERROR: Application not accessible at $BASE_URL"
  echo "Please ensure Docker containers are running: docker-compose up -d"
  exit 1
fi

echo "Application is accessible. Starting load test..."
echo ""

# Install Playwright browsers if needed
if [ ! -d "$HOME/.cache/ms-playwright" ]; then
  echo "Installing Playwright browsers..."
  npx playwright install chromium
fi

# Run the load test
export CONCURRENT_USERS
export BASE_URL
export TEST_DURATION_MS=$((DURATION_SECONDS * 1000))

START_TIME=$(date +%s)

npx playwright test --config=playwright.config.js

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

echo ""
echo "=========================================="
echo "Load Test Complete"
echo "=========================================="
echo "Total Duration: ${ELAPSED}s"
echo "Results saved to: test-results/"
echo ""
echo "View HTML report: npx playwright show-report playwright-report/html"
echo "=========================================="
