#!/bin/bash
# owl MCP Integration Script for ExpressCart
# Usage: ./scripts/owl-integration.sh [command] [args...]

set -e

OWL_BIN="/usr/local/bin/owl"
CONFIG_DIR="/home/agungdarmawan/.owl"
EXPRESSCART_DIR="/home/agungdarmawan/expresscart-demo"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()   { echo -e "${GREEN}[owl-integration]${NC} $*"; }
warn()  { echo -e "${YELLOW}[owl-integration]${NC} $*"; }
error() { echo -e "${RED}[owl-integration]${NC} $*"; }

check_owl() {
    if ! command -v owl &> /dev/null; then
        error "owl CLI not found at $OWL_BIN"
        exit 1
    fi
    log "owl CLI found: $(owl --version | head -1)"
}

check_config() {
    if [[ ! -f "$CONFIG_DIR/config.yaml" ]]; then
        error "owl config not found at $CONFIG_DIR/config.yaml"
        exit 1
    fi
    log "Config found: $CONFIG_DIR/config.yaml"
}

# Exec helper: runs `owl exec <tool> -f json ...` and extracts the inner JSON from the output field
owl_exec() {
    local tool="$1"; shift
    local raw
    raw=$(owl exec "$tool" -f json "$@" 2>&1)
    # Extract the inner JSON from the 'output' field
    echo "$raw" | jq -r '.output' 2>/dev/null || echo "$raw"
}

# ── ExpressCart-specific functions ──

health_check() {
    log "Running Truewatch health check..."
    local result
    result=$(owl_exec owl.monitor.list --page_size 1 2>/dev/null)
    if echo "$result" | jq -e '.success' > /dev/null 2>&1 && echo "$result" | jq -e '.data.items[0]' > /dev/null 2>&1; then
        log "Truewatch API: OK"
    else
        error "Truewatch API: FAILED"
        return 1
    fi
}

profile_summary() {
    local start_ms="${1:-$(($(date +%s) - 3600))000}"
    local end_ms="${2:-$(date +%s)000}"

    log "Querying profiling data (namespace: P)..."
    local result
    result=$(owl_exec owl.data.query \
        --namespace "P" \
        --start_time "$start_ms" \
        --end_time "$end_ms" \
        --search "service:expresscart" 2>/dev/null)
    echo "$result" | jq '.data[] | {profile_id, service, env, type, start, end}' 2>/dev/null || warn "No profiling data found"
}

profile_get_summary() {
    local profile_id="$1"
    if [[ -z "$profile_id" ]]; then
        error "profile_id required. Usage: $0 profile-summary <profile_id>"
        exit 1
    fi
    log "Getting profiling summary for $profile_id..."
    local result
    result=$(owl_exec owl.profiling.get_summary --profile_id "$profile_id" 2>/dev/null)
    echo "$result" | jq '.' 2>/dev/null || warn "No summary found"
}

monitor_list() {
    log "Listing Truewatch monitors for ExpressCart..."
    local result
    result=$(owl_exec owl.monitor.list --page_size 20 2>/dev/null)
    echo "$result" | jq '.data.items[] | {name: .name, status: .status, uuid: .uuid, type: .monitor_type}' 2>/dev/null || warn "No monitors found"
}

dashboard_create() {
    local name="${1:-ExpressCart Dashboard}"
    log "Creating ExpressCart dashboard..."
    local result
    result=$(owl_exec owl.dashboard.create --name "$name" 2>/dev/null)
    echo "$result" | jq '{uuid: .uuid, name: .name}' 2>/dev/null || error "Dashboard creation failed"
}

logs_query() {
    local start_ms="${1:-$(($(date +%s) - 3600))000}"
    local end_ms="${2:-$(date +%s)000}"

    log "Querying ExpressCart logs..."
    local result
    result=$(owl_exec owl.data.query \
        --namespace "logging" \
        --start_time "$start_ms" \
        --end_time "$end_ms" \
        --search "service:expresscart" 2>/dev/null)
    echo "$result" | jq '.data[] | {time: .time, level: .level, message: .message}' | head -20 || warn "No logs found"
}

metrics_query() {
    local start_ms="${1:-$(($(date +%s) - 3600))000}"
    local end_ms="${2:-$(date +%s)000}"

    log "Querying ExpressCart metrics..."
    local result
    result=$(owl_exec owl.data.query \
        --namespace "metrics" \
        --start_time "$start_ms" \
        --end_time "$end_ms" \
        --search "service:expresscart" 2>/dev/null)
    echo "$result" | jq '.data[] | {metric: .metric, value: .value, tags: .tags}' | head -20 || warn "No metrics found"
}

gen_monitor_config() {
    cat > "$EXPRESSCART_DIR/owl-monitors.json" << 'MONITOR_EOF'
{
  "monitors": [
    {
      "name": "expresscart-high-error-rate",
      "type": "error_rate",
      "query": "service:expresscart AND status_code:>=500",
      "threshold": 0.05,
      "window": "5m"
    },
    {
      "name": "expresscart-high-latency",
      "type": "latency",
      "query": "service:expresscart",
      "threshold": 2000,
      "window": "5m"
    },
    {
      "name": "expresscart-low-throughput",
      "type": "throughput",
      "query": "service:expresscart",
      "threshold": 10,
      "window": "5m"
    }
  ]
}
MONITOR_EOF
    log "Generated owl-monitors.json"
}

list_tools() {
    owl list -f json | jq '.[] | {name: .name, description: .description}'
}

# ── Dispatcher ──

case "${1:-help}" in
    sync)
        check_owl
        log "Syncing owl tools from registry..."
        owl sync -f json | jq -r '.synced // "completed"'
        ;;
    health)
        check_owl
        check_config
        health_check
        ;;
    profiling)
        check_owl
        check_config
        profiling_start_ms="${2:-$(($(date +%s) - 3600))000}"
        profiling_end_ms="${3:-$(date +%s)000}"
        log "Querying profiling data (namespace: P)..."
        profiling_result=$(owl_exec owl.data.query \
            --namespace "P" \
            --start_time "$profiling_start_ms" \
            --end_time "$profiling_end_ms" \
            --search "service:expresscart" 2>/dev/null)
        echo "$profiling_result" | jq '.data[] | {profile_id, service, env, type, start, end}' 2>/dev/null || warn "No profiling data found"
        ;;
    profile-summary)
        check_owl
        check_config
        profile_get_summary "${2}"
        ;;
    monitors)
        check_owl
        check_config
        monitor_list
        ;;
    dashboard)
        check_owl
        check_config
        dashboard_name="${2:-ExpressCart Dashboard}"
        log "Creating ExpressCart dashboard..."
        dashboard_result=$(owl_exec owl.dashboard.create --name "$dashboard_name" 2>/dev/null)
        echo "$dashboard_result" | jq '{uuid: .uuid, name: .name}' 2>/dev/null || error "Dashboard creation failed"
        ;;
    logs)
        check_owl
        check_config
        logs_start_ms="${2:-$(($(date +%s) - 3600))000}"
        logs_end_ms="${3:-$(date +%s)000}"
        log "Querying ExpressCart logs..."
        logs_result=$(owl_exec owl.data.query \
            --namespace "logging" \
            --start_time "$logs_start_ms" \
            --end_time "$logs_end_ms" \
            --search "service:expresscart" 2>/dev/null)
        echo "$logs_result" | jq '.data[] | {time: .time, level: .level, message: .message}' | head -20 || warn "No logs found"
        ;;
    metrics)
        check_owl
        check_config
        metrics_start_ms="${2:-$(($(date +%s) - 3600))000}"
        metrics_end_ms="${3:-$(date +%s)000}"
        log "Querying ExpressCart metrics..."
        metrics_result=$(owl_exec owl.data.query \
            --namespace "metrics" \
            --start_time "$metrics_start_ms" \
            --end_time "$metrics_end_ms" \
            --search "service:expresscart" 2>/dev/null)
        echo "$metrics_result" | jq '.data[] | {metric: .metric, value: .value, tags: .tags}' | head -20 || warn "No metrics found"
        ;;
    gen-config)
        check_owl
        gen_monitor_config
        ;;
    list-tools)
        check_owl
        owl list -f json | jq '.[] | {name: .name, description: .description}'
        ;;
    *)
        cat << 'USAGE_EOF'
owl-integration.sh - Truewatch owl MCP integration for ExpressCart

Usage: ./scripts/owl-integration.sh <command> [args]

Commands:
  sync           Sync tools from owl registry
  health         Check Truewatch API health
  profiling      Query profiling data [start_ms] [end_ms]
  profile-summary Get profiling summary for a profile_id
  monitors       List Truewatch monitors
  dashboard      Create ExpressCart dashboard [name]
  logs           Query ExpressCart logs [start_ms] [end_ms]
  metrics        Query ExpressCart metrics [start_ms] [end_ms]
  gen-config     Generate ExpressCart monitor config
  list-tools     List all available owl tools

Examples:
  ./scripts/owl-integration.sh health
  ./scripts/owl-integration.sh profiling 1701234000000 1701237600000
  ./scripts/owl-integration.sh profile-summary prof_abc123
  ./scripts/owl-integration.sh dashboard "ExpressCart Production"
  ./scripts/owl-integration.sh logs 1701234000000 1701237600000
USAGE_EOF
        ;;
esac
