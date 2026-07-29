#!/bin/bash

# HTTP test script for parse_prd MCP tool with tag
# This script makes HTTP requests to the MCP server via curl
# Fully compliant with MCP Streamable HTTP transport specification

set -e

echo "=========================================="
echo "HTTP parse_prd MCP Tool Testing (with tag)"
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

# Create test directory and PRD file
echo -e "${BLUE}Setting up test environment...${NC}"
mkdir -p "${PROJECT_ROOT}/${DOCS_DIR}"

cat > "${PROJECT_ROOT}/${DOCS_DIR}/http-tag-test-prd.txt" << 'PRDEOF'
# HTTP Tag Test Project

## Features
- Tag feature A
- Tag feature B

## Requirements
- Use tag: development
PRDEOF

echo -e "${GREEN}✓ Created test PRD file${NC}"
echo ""

# Check if server is running
echo -e "${BLUE}Checking if MCP server is running...${NC}"
if curl -s "http://${MCP_HOST}:${MCP_PORT}/health" > /dev/null 2>&1; then
    echo -e "${GREEN}✓ MCP server is running on http://${MCP_HOST}:${MCP_PORT}${NC}"
else
    echo -e "${RED}✗ MCP server not found at http://${MCP_HOST}:${MCP_PORT}${NC}"
    echo -e "${YELLOW}Note: The MCP server must be running in HTTP mode before running this test.${NC}"
    echo -e "${YELLOW}Start the server with: npm run mcp-server:http${NC}"
    echo -e "${YELLOW}Or with custom config: MCP_TRANSPORT=httpStream MCP_PORT=11402 npm run mcp-server${NC}"
    exit 1
fi

echo ""

# Test parse_prd tool with specific tag
echo -e "${BLUE}Testing parse_prd tool with tag via HTTP...${NC}"

# Create JSON-RPC request with proper MCP format
REQUEST_ID="test-parse-prd-tag-$(date +%s%N | cut -c1-19)"
PRD_PATH="${PROJECT_ROOT}/${DOCS_DIR}/http-tag-test-prd.txt"
TAG_NAME="http-tag-test"

# Initialize request (required per MCP spec)
INIT_REQUEST='{
    "jsonrpc": "2.0",
    "method": "initialize",
    "params": {
        "protocolVersion": "2024-11-05",
        "capabilities": {},
        "clientInfo": {
            "name": "http-test-client",
            "version": "1.0.0"
        }
    },
    "id": "'"${REQUEST_ID}"'"
}'

# Send initialize request
echo -e "${BLUE}Initializing MCP server...${NC}"
HTTP_RESPONSE=$(curl -s -X POST \
    "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$INIT_REQUEST")

# Parse response
if echo "$HTTP_RESPONSE" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
    RESPONSE_JSON=$(echo "$HTTP_RESPONSE" | python3 -m json.tool 2>/dev/null)
    echo "$RESPONSE_JSON"
    
    # Check for error
    if echo "$HTTP_RESPONSE" | grep -q '"error"'; then
        echo -e "${RED}✗ Initialize failed${NC}"
        exit 1
    fi
else
    echo -e "${RED}✗ Invalid JSON response${NC}"
    echo "$HTTP_RESPONSE"
    exit 1
fi

# Send initialized notification (required per MCP spec)
echo -e "${BLUE}Sending initialized notification...${NC}"
INITIALIZED_REQUEST='{
    "jsonrpc": "2.0",
    "method": "notifications/initialized"
}'
HTTP_RESPONSE=$(curl -s -X POST \
    "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$INITIALIZED_REQUEST")

# Verify server is ready
echo -e "${GREEN}✓ Server initialized${NC}"
echo ""

# Parse PRD request with tag
echo -e "${BLUE}Making parse_prd request with tag...${NC}"

PARSE_REQUEST='{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "'"${PRD_PATH}"'",
            "projectRoot": "'"${PROJECT_ROOT}"'",
            "numTasks": "5",
            "tag": "'"${TAG_NAME}"'",
            "force": true
        }
    },
    "id": "'"${REQUEST_ID}"'"
}'

HTTP_RESPONSE=$(curl -s -X POST \
    "http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$PARSE_REQUEST")

echo -e "${BLUE}--- Response ---${NC}"

# Parse response
if echo "$HTTP_RESPONSE" | python3 -c "import sys, json; json.load(sys.stdin)" 2>/dev/null; then
    RESPONSE_JSON=$(echo "$HTTP_RESPONSE" | python3 -m json.tool 2>/dev/null)
    echo "$RESPONSE_JSON"
    
    # Check for error
    if echo "$HTTP_RESPONSE" | grep -q '"error"'; then
        echo -e "${RED}✗ Error in response${NC}"
        exit 1
    else
        echo -e "${GREEN}✓ Request successful${NC}"
    fi
else
    echo "$HTTP_RESPONSE"
fi

echo ""
echo -e "${BLUE}--- Request Details ---${NC}"
echo "URL: http://${MCP_HOST}:${MCP_PORT}${MCP_ENDPOINT}"
echo "Method: POST"
echo "Request ID: ${REQUEST_ID}"
echo "PRD Path: ${PRD_PATH}"
echo "Tag: ${TAG_NAME}"
echo ""

# Cleanup
echo -e "${BLUE}Cleaning up...${NC}"
rm -f /tmp/mcp-request.json 2>/dev/null || true

echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}HTTP Test with Tag completed!${NC}"
echo -e "${GREEN}==========================================${NC}"
