#!/bin/bash

# Quick test script for parse_prd MCP tool
# This script shows the JSON-RPC format for calling parse_prd

echo "=========================================="
echo "parse_prd MCP Tool - Quick Test"
echo "=========================================="
echo ""

# Configuration
PROJECT_ROOT="/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
DOCS_DIR=".taskmaster/docs"

# Create test directory and PRD file
mkdir -p "${PROJECT_ROOT}/${DOCS_DIR}"

cat > "${PROJECT_ROOT}/${DOCS_DIR}/quick-test-prd.txt" << 'PRDEOF'
# Quick Test Project

## Features
- User authentication
- Data persistence
- REST API

## Requirements
- Node.js 18+
- PostgreSQL
- Redis
PRDEOF

echo "✓ Created test PRD file"
echo ""

# Show the JSON-RPC format for calling parse_prd
echo "JSON-RPC Format for parse_prd:"
echo "=========================================="
echo ""

cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/quick-test-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
        }
    },
    "id": 1
}
EOF

echo ""
echo "=========================================="
echo "To test with MCP Inspector:"
echo "=========================================="
echo ""
echo "1. Start the MCP server:"
echo "   cd ${PROJECT_ROOT}"
echo "   npm run mcp-server"
echo ""
echo "2. Open http://localhost:6274 in your browser"
echo ""
echo "3. Find 'parse_prd' in the tools list"
echo ""
echo "4. Fill in the parameters:"
echo "   - input: ${PROJECT_ROOT}/${DOCS_DIR}/quick-test-prd.txt"
echo "   - projectRoot: ${PROJECT_ROOT}"
echo ""
echo "5. Click 'Call Tool'"
echo ""
