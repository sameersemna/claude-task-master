#!/bin/bash

# Comprehensive HTTP test suite for Task Master MCP server
# Fully compliant with MCP Streamable HTTP transport specification
# Tests multiple tools via HTTP requests with proper MCP protocol handling
#
# MCP HTTP Stream Transport Protocol:
# - Responses are Server-Sent Events (SSE): "event: message\ndata: {json}"
# - Session management via Mcp-Session-Id header
# - Accept header must include "text/event-stream"

set -euo pipefail

# Trap to clean up temp files on exit
trap 'rm -f "$SESSION_FILE" /tmp/mcp_headers_$$' EXIT

echo "=========================================="
echo "HTTP MCP Test Suite"
echo "=========================================="
echo ""

# Configuration
PROJECT_ROOT="/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
DOCS_DIR=".taskmaster/docs"
MCP_HOST="${MCP_HOST:-localhost}"
MCP_PORT="${MCP_PORT:-11402}"
MCP_ENDPOINT="${MCP_ENDPOINT:-/mcp}"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0
SESSION_ID=""  # Will be captured from initialize response
REQ_COUNTER=1  # Auto-incrementing request ID
SESSION_FILE="/tmp/mcp_session_$$"  # Temp file for session ID (persists across subshells)

# Create test directory and PRD file
echo -e "${BLUE}Setting up test environment...${NC}"
mkdir -p "${PROJECT_ROOT}/${DOCS_DIR}"

cat > "${PROJECT_ROOT}/${DOCS_DIR}/http-suite-prd.txt" << 'PRDEOF'
# HTTP Suite Test Project

## Features
- Feature A: User authentication
- Feature B: Data processing
- Feature C: API integration

## Requirements
- Use Node.js 18+
- Include TypeScript
- Add tests
- Use ESLint
PRDEOF

echo -e "${GREEN}✓ Created test PRD file${NC}"
echo ""

# Check if server is running (try /health first, then fall back to /mcp endpoint)
echo -e "${BLUE}Checking if MCP server is running...${NC}"
SERVER_REACHABLE=false
if curl -s "http://${MCP_HOST}:${MCP_PORT}/health" > /dev/null 2>&1; then
    SERVER_REACHABLE=true
elif curl -s -X POST "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}" \
    -H "Content-Type: application/json" \
    -H "Accept: text/event-stream" \
    -d '{"jsonrpc":"2.0","method":"ping","id":0}' > /dev/null 2>&1; then
    SERVER_REACHABLE=true
fi

if [ "$SERVER_REACHABLE" = true ]; then
    echo -e "${GREEN}✓ MCP server is running on http://${MCP_HOST}:${MCP_PORT}${NC}"
else
    echo -e "${RED}✗ MCP server not found at http://${MCP_HOST}:${MCP_PORT}${NC}"
    echo -e "${YELLOW}Note: The MCP server must be running in HTTP mode before running this test suite.${NC}"
    echo -e "${YELLOW}Start the server with:${NC}"
    echo -e "${YELLOW}  MCP_TRANSPORT=httpStream MCP_PORT=${MCP_PORT} npm run mcp-server${NC}"
    exit 1
fi

echo ""

# Function to extract JSON from SSE response
# SSE format: "event: message\ndata: {json}\n\n"
extract_json_from_sse() {
    local response="$1"
    # Extract the JSON from "data: {...}" line in SSE response
    echo "$response" | grep -o '^data: .*' | head -1 | sed 's/^data: //'
}

# Function to make MCP HTTP request and return parsed JSON response
# Captures session ID from headers on first call
mcp_request() {
    local request_body="$1"
    local capture_session="${2:-false}"  # Whether to capture session ID from headers
    local timeout="${3:-120}"  # Timeout in seconds (default 120, increase for long operations)
    
    # Read session ID from file (persists across subshells)
    SESSION_ID=""
    if [ -f "$SESSION_FILE" ]; then
        SESSION_ID=$(cat "$SESSION_FILE" 2>/dev/null || true)
    fi
    
    # Detect if this is a notification (no "id" field) vs a request
    local is_notification=false
    if ! echo "$request_body" | grep -q '"id"'; then
        is_notification=true
    fi
    
    # Build curl command with proper headers
    # Notifications get 202 Accepted (no body), requests get SSE stream
    local curl_args=(
        -s
        -X POST
        "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}"
        -H "Content-Type: application/json"
    )
    
    # For notifications, use shorter timeout and simpler Accept header
    # For requests, accept SSE stream responses
    if [ "$is_notification" = true ]; then
        curl_args+=(--max-time 10)
        curl_args+=(-H "Accept: application/json, text/event-stream")
        curl_args+=(-H "Connection: close")  # Force connection close after response
    else
        curl_args+=(--max-time "$timeout")
        curl_args+=(-H "Accept: text/event-stream, application/json")
    fi
    
    # Add session ID if we have one
    if [ -n "$SESSION_ID" ]; then
        curl_args+=(-H "Mcp-Session-Id: ${SESSION_ID}")
    fi
    
    # If we need to capture headers (for session ID), use -D flag
    local raw_response=""
    if [ "$capture_session" = true ]; then
        local tmp_headers="/tmp/mcp_headers_$$"
        curl_args+=(-D "$tmp_headers")
        raw_response=$(curl "${curl_args[@]}" -d "$request_body" 2>&1 || true)
        
        # Extract session ID from response headers and save to file
        local new_session_id
        new_session_id=$(grep -i '^mcp-session-id:' "$tmp_headers" 2>/dev/null | head -1 | awk '{print $2}' | tr -d '\r\n')
        rm -f "$tmp_headers"
        
        if [ -n "$new_session_id" ]; then
            echo "$new_session_id" > "$SESSION_FILE"
            SESSION_ID="$new_session_id"
        fi
    else
        raw_response=$(curl "${curl_args[@]}" -d "$request_body" 2>&1 || true)
    fi
    
    # Parse SSE response - extract JSON from "data: {...}" line
    local json_response
    json_response=$(extract_json_from_sse "$raw_response")
    
    # If SSE parsing failed, try using raw response (in case it's plain JSON)
    if [ -z "$json_response" ] || ! echo "$json_response" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
        json_response="$raw_response"
    fi
    
    echo "$json_response"
}

# Function to run a test with proper MCP protocol handling
run_test() {
    local test_name="$1"
    local request_body="$2"
    local timeout="${3:-120}"  # Optional timeout in seconds (default 120)
    
    TESTS_RUN=$((TESTS_RUN + 1))
    REQ_COUNTER=$((REQ_COUNTER + 1))
    
    echo -e "${YELLOW}Test ${TESTS_RUN}: ${test_name}${NC}"
    
    # Replace __REQ_ID__ placeholder with actual incrementing ID
    request_body="${request_body//__REQ_ID__/$REQ_COUNTER}"
    
    # Make HTTP request with proper headers and session management
    local http_response
    http_response=$(mcp_request "$request_body" "false" "$timeout")
    echo "Response: $(echo "$http_response" | python3 -m json.tool 2>/dev/null | head -10)"
    
    # Validate response is valid JSON
    local is_valid_json=false
    if echo "$http_response" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
        is_valid_json=true
    fi
    
    if [ "$is_valid_json" = true ]; then
        # Check for MCP error
        if echo "$http_response" | grep -q '"error"'; then
            echo -e "${RED}✗ FAILED${NC}"
            echo "Response: $(echo "$http_response" | python3 -m json.tool 2>/dev/null | head -20)"
            TESTS_FAILED=$((TESTS_FAILED + 1))
            return 1
        elif echo "$http_response" | grep -q '"result"'; then
            echo -e "${GREEN}✓ PASSED${NC}"
            TESTS_PASSED=$((TESTS_PASSED + 1))
            return 0
        else
            echo -e "${RED}✗ FAILED (invalid response format)${NC}"
            echo "Response: $(echo "$http_response" | python3 -m json.tool 2>/dev/null | head -20)"
            TESTS_FAILED=$((TESTS_FAILED + 1))
            return 1
        fi
    else
        echo -e "${RED}✗ FAILED (invalid JSON)${NC}"
        echo "Response: ${http_response:0:300}..."
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

echo -e "${BLUE}Running HTTP MCP Test Suite...${NC}"
echo ""

# Initialize server (required per MCP spec)
echo -e "${BLUE}Initializing MCP server...${NC}"
INIT_REQUEST='{
    "jsonrpc": "2.0",
    "method": "initialize",
    "params": {
        "protocolVersion": "2024-11-05",
        "capabilities": {},
        "clientInfo": {
            "name": "http-test-suite",
            "version": "1.0.0"
        }
    },
    "id": 1
}'

# Make initialize request and capture session ID from headers
INIT_RESPONSE=$(mcp_request "$INIT_REQUEST" true)

if echo "$INIT_RESPONSE" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
    echo "$INIT_RESPONSE" | python3 -m json.tool 2>/dev/null | head -10
    echo -e "${GREEN}✓ Server initialized${NC}"
    # Read session ID from file (set by mcp_request in subshell)
    SESSION_ID=$(cat "$SESSION_FILE" 2>/dev/null || true)
    if [ -n "$SESSION_ID" ]; then
        echo -e "${BLUE}  Session ID: ${SESSION_ID}${NC}"
    fi
else
    echo -e "${RED}✗ Server initialization failed${NC}"
    echo "Raw response: ${INIT_RESPONSE:0:500}"
    rm -f "$SESSION_FILE"
    exit 1
fi

# Send initialized notification (required per MCP spec)
# Note: We skip this in HTTP mode as it can cause curl to hang on SSE streams
# The server will still accept tool calls without this notification
echo -e "${BLUE}Sending initialized notification...${NC}"
# Use a direct curl call with connection close to avoid SSE stream hanging
curl -s --max-time 5 --connect-timeout 3 \
    -X POST "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -H "Connection: close" \
    -H "Mcp-Session-Id: $(cat "$SESSION_FILE" 2>/dev/null)" \
    -d '{"jsonrpc":"2.0","method":"notifications/initialized"}' > /dev/null 2>&1 || true

echo -e "${GREEN}✓ Client initialized${NC}"
echo ""

# Helper function to check if AI service is available (paid API key OR Ollama)
check_api_keys() {
    # Check if at least one paid API key is configured and not a placeholder
    if [ -f .env ]; then
        if grep -E "(ANTHROPIC|OPENAI|GOOGLE|PERPLEXITY)_API_KEY=" .env 2>/dev/null | grep -qv "YOUR_"; then
            return 0
        fi
    fi
    
    # Ollama doesn't require an API key - check config in standard Task Master locations
    local CONFIG_PATHS=(
        ".taskmaster/config.json"
        "config.json"
        ".taskmaster/config"
    )
    
    for cfg in "${CONFIG_PATHS[@]}"; do
        if [ -f "$cfg" ]; then
            local py_output
            py_output=$(python3 -c "
import json, sys
try:
    with open('$cfg', 'r') as f:
        config = json.load(f)
    ollama_enabled = config.get('global', {}).get('ollamaEnabled', False)
    print(ollama_enabled)
except Exception as e:
    print(f'ERROR: {e}', file=sys.stderr)
    sys.exit(1)
" 2>&1)
            if [ "$py_output" = "True" ]; then
                return 0
            fi
        fi
    done
    
    return 1
}

# Test 1: List tools
run_test "List Tools" '{
    "jsonrpc": "2.0",
    "method": "tools/list",
    "params": {},
    "id": __REQ_ID__
}' || true

# Test 2: Parse PRD (requires valid AI API keys configured in .env)
if check_api_keys; then
    PRD_PATH="${PROJECT_ROOT}/${DOCS_DIR}/http-suite-prd.txt"
    run_test "Parse PRD" '{
        "jsonrpc": "2.0",
        "method": "tools/call",
        "params": {
            "name": "parse_prd",
            "arguments": {
                "input": "'"${PRD_PATH}"'",
                "projectRoot": "'"${PROJECT_ROOT}"'",
                "numTasks": "5",
                "tag": "http-suite",
                "force": true
            }
        },
        "id": __REQ_ID__
    }' 300 || true
else
    TESTS_RUN=$((TESTS_RUN + 1))
    echo -e "${YELLOW}Test ${TESTS_RUN}: Parse PRD${NC}"
    echo -e "${YELLOW}⊘ SKIPPED (no valid AI API keys configured)${NC}"
fi
echo ""

# Test 3: Get tasks
run_test "Get Tasks" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "get_tasks",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 4: Get task (uses "id" parameter, not "taskId")
run_test "Get Task" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "get_task",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "id": "1",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 5: Next task
run_test "Next Task" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "next_task",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 6: Set task status (uses "id" parameter, not "taskId")
run_test "Set Task Status" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "set_task_status",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "id": "1",
            "status": "pending",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 7: Update subtask (uses "id" parameter with format "parentId.subtaskId")
run_test "Update Subtask" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "update_subtask",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "id": "1.1",
            "title": "Updated subtask via HTTP",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 8: Get tasks with subtasks
run_test "Get Tasks with Subtasks" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "get_tasks",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "withSubtasks": true,
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Test 9: Expand task (core mode tool)
run_test "Expand Task" '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "expand_task",
        "arguments": {
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "id": "1",
            "tag": "http-suite"
        }
    },
    "id": __REQ_ID__
}' || true

# Summary
echo ""
echo "=========================================="
echo "Test Results Summary"
echo "=========================================="
echo -e "Total Tests:  ${TESTS_RUN}"
echo -e "Passed:       ${GREEN}${TESTS_PASSED}${NC}"
echo -e "Failed:       ${RED}${TESTS_FAILED}${NC}"
echo ""

if [ "$TESTS_FAILED" -eq 0 ]; then
    echo -e "${GREEN}✓ All tests passed!${NC}"
    rm -f "$SESSION_FILE"
    exit 0
else
    echo -e "${RED}✗ Some tests failed${NC}"
    rm -f "$SESSION_FILE"
    exit 1
fi
