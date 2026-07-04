#!/bin/bash

# Test script for parse_prd MCP tool
# This script demonstrates how to test the parse_prd tool using MCP protocol

set -e

echo "=========================================="
echo "Testing parse_prd MCP Tool"
echo "=========================================="
echo ""

# Configuration
PROJECT_ROOT="/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
PRD_FILE="${PROJECT_ROOT}/test-prd.txt"
TASKS_FILE="${PROJECT_ROOT}/.taskmaster/tasks/tasks.json"
DOCS_DIR=".taskmaster/docs"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Create test directory structure
echo -e "${BLUE}Setting up test environment...${NC}"

# Create docs directory if it doesn't exist
mkdir -p "${PROJECT_ROOT}/${DOCS_DIR}"

# Copy test PRD to docs directory
cp "${PRD_FILE}" "${PROJECT_ROOT}/${DOCS_DIR}/prd.txt"
echo -e "${GREEN}✓ Created ${DOCS_DIR}/prd.txt${NC}"

# Start MCP server in background
echo -e "${BLUE}Starting MCP server...${NC}"
cd "${PROJECT_ROOT}"

# Start the MCP server with stdio transport
node dist/mcp-server.js > /tmp/mcp-server.log 2>&1 &
MCP_PID=$!
echo -e "${GREEN}✓ MCP server started (PID: ${MCP_PID})${NC}"

# Wait for server to be ready
sleep 2

# Function to send MCP JSON-RPC request
send_mcp_request() {
    local method=$1
    local params=$2
    
    cat <<EOF | node -e "
const readline = require('readline');
const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout,
  terminal: false
});

rl.on('line', (line) => {
  const request = JSON.parse(line);
  console.log(JSON.stringify(request));
});
"
    {
        "jsonrpc": "2.0",
        "method": "${method}",
        "params": ${params},
        "id": 1
    }
EOF
}

# Function to make MCP tool call
make_tool_call() {
    local tool_name=$1
    local params=$2
    
    cat <<EOF
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "${tool_name}",
        "arguments": ${params}
    },
    "id": 1
}
EOF
}

# Test 1: Basic parse_prd call with minimal parameters
echo ""
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Test 1: Basic parse_prd call${NC}"
echo -e "${BLUE}==========================================${NC}"

# Create a simple PRD file for testing
cat > /tmp/test-prd.txt << 'PRDEOF'
# Simple Test Project

## Overview
This is a simple test project to verify parse-prd functionality.

## Features
- User authentication
- Data persistence
- REST API endpoints

## Requirements
- Node.js 18+
- PostgreSQL database
- Redis cache
PRDEOF

# Make the tool call
TOOL_CALL=$(make_tool_call "parse_prd" '{
    "input": "/tmp/test-prd.txt",
    "projectRoot": "/tmp",
    "output": "/tmp/test-tasks.json",
    "numTasks": "5",
    "force": true
}')

echo "Tool call request:"
echo "${TOOL_CALL}" | jq .

# Note: In a real scenario, you would send this to the MCP server via stdio
# For now, we'll just show what the request looks like
echo ""
echo -e "${YELLOW}Note: To actually test with the running MCP server, use MCP Inspector:${NC}"
echo -e "${YELLOW}  1. Open http://localhost:6274 in your browser${NC}"
echo -e "${YELLOW}  2. Find 'parse_prd' in the tools list${NC}"
echo -e "${YELLOW}  3. Fill in the parameters and click 'Call Tool'${NC}"
echo ""

# Test 2: Parse PRD with tag context
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Test 2: parse_prd with tag context${NC}"
echo -e "${BLUE}==========================================${NC}"

cat > /tmp/test-prd-tag.txt << 'PRDEOF'
# Project with Tag Context

## Features
- Feature A
- Feature B

## Requirements
- Use tag: development
PRDEOF

echo "Tool call with tag:"
echo '{"input": "/tmp/test-prd-tag.txt", "projectRoot": "/tmp", "tag": "development", "output": "/tmp/test-tasks-tag.json", "numTasks": "3", "force": true}' | jq .
echo ""

# Test 3: Parse PRD with research enabled
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Test 3: parse_prd with research enabled${NC}"
echo -e "${BLUE}==========================================${NC}"

echo "Tool call with research:"
echo '{"input": "/tmp/test-prd.txt", "projectRoot": "/tmp", "output": "/tmp/test-tasks-research.json", "numTasks": "5", "force": true, "research": true}' | jq .
echo ""

# Test 4: Append to existing tasks
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Test 4: Append to existing tasks${NC}"
echo -e "${BLUE}==========================================${NC}"

echo "Tool call to append:"
echo '{"input": "/tmp/test-prd.txt", "projectRoot": "/tmp", "output": "/tmp/test-tasks-append.json", "numTasks": "5", "force": true, "append": true}' | jq .
echo ""

# Cleanup
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Cleanup${NC}"
echo -e "${BLUE}==========================================${NC}"

# Stop MCP server
kill ${MCP_PID} 2>/dev/null || true
echo -e "${GREEN}✓ MCP server stopped${NC}"

# Show server logs
echo ""
echo -e "${BLUE}MCP Server Logs:${NC}"
cat /tmp/mcp-server.log | grep -E "^\[INFO\]|^\[WARN\]|^\[ERROR\]|Registered" || echo "No logs found"

echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}Test script completed!${NC}"
echo -e "${GREEN}==========================================${NC}"
echo ""
echo -e "${YELLOW}To test with MCP Inspector:${NC}"
echo -e "${YELLOW}  1. Run: npm run mcp-server${NC}"
echo -e "${YELLOW}  2. Open http://localhost:6274 in your browser${NC}"
echo -e "${YELLOW}  3. Find 'parse_prd' in the tools list${NC}"
echo -e "${YELLOW}  4. Fill in parameters and click 'Call Tool'${NC}"
echo ""
echo -e "${YELLOW}Example parameters for parse_prd:${NC}"
echo -e "${YELLOW}  input: /path/to/your/prd.txt${NC}"
echo -e "${YELLOW}  projectRoot: /absolute/path/to/project${NC}"
echo -e "${YELLOW}  output: /path/to/tasks.json (optional)${NC}"
echo -e "${YELLOW}  numTasks: 10 (optional, default: 10)${NC}"
echo -e "${YELLOW}  tag: master (optional)${NC}"
echo -e "${YELLOW}  force: true (optional, default: false)${NC}"
echo -e "${YELLOW}  research: false (optional, default: false)${NC}"
echo -e "${YELLOW}  append: false (optional, default: false)${NC}"
echo ""
