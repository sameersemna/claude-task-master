#!/bin/bash

# Advanced test script for parse_prd MCP tool
# This script demonstrates how to test the parse_prd tool using MCP protocol
# It can work with MCP Inspector or any MCP client

set -e

echo "=========================================="
echo "Advanced parse_prd MCP Tool Testing"
echo "=========================================="
echo ""

# Configuration
PROJECT_ROOT="/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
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

# Create test PRD files
cat > "${PROJECT_ROOT}/${DOCS_DIR}/test-project-prd.txt" << 'PRDEOF'
# Test Project Requirements

## Project Overview
This is a simple web application for managing tasks and projects.

## Features
- User authentication with email/password
- Task management (create, read, update, delete)
- Project organization with tags
- Dashboard with statistics
- Export data to JSON/CSV

## Technical Requirements
- Backend: Node.js with Express
- Database: PostgreSQL
- Cache: Redis
- Frontend: React with TypeScript
- CI/CD: GitHub Actions
- Testing: Jest for backend, Vitest for frontend

## Timeline
- Phase 1: Setup and authentication (2 weeks)
- Phase 2: Core features (3 weeks)
- Phase 3: Advanced features (2 weeks)
- Phase 4: Testing and deployment (1 week)
PRDEOF

cat > "${PROJECT_ROOT}/${DOCS_DIR}/api-service-prd.txt" << 'PRDEOF'
# API Service Requirements

## Overview
A RESTful API service for managing user data and analytics.

## Features
- User CRUD operations
- Analytics dashboard
- Report generation
- API rate limiting
- Authentication middleware

## Requirements
- Node.js 18+
- Express.js
- MongoDB
- Redis for caching
- Swagger documentation

## Deployment
- Docker containerization
- Kubernetes orchestration
- Auto-scaling enabled
PRDEOF

echo -e "${GREEN}✓ Created test PRD files in ${DOCS_DIR}/${NC}"
echo ""

# Function to display tool call examples
show_tool_call_examples() {
    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}parse_prd Tool Call Examples${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""
    
    echo -e "${YELLOW}Example 1: Basic parse with default settings${NC}"
    cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/test-project-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
        }
    },
    "id": 1
}
EOF
    echo ""
    
    echo -e "${YELLOW}Example 2: Parse with custom output path and number of tasks${NC}"
    cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/api-service-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master",
            "output": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/tasks/api-tasks.json",
            "numTasks": "15",
            "force": true
        }
    },
    "id": 2
}
EOF
    echo ""
    
    echo -e "${YELLOW}Example 3: Parse with tag context${NC}"
    cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/test-project-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master",
            "tag": "development",
            "numTasks": "10",
            "force": true
        }
    },
    "id": 3
}
EOF
    echo ""
    
    echo -e "${YELLOW}Example 4: Parse with research enabled${NC}"
    cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/test-project-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master",
            "research": true,
            "numTasks": "10",
            "force": true
        }
    },
    "id": 4
}
EOF
    echo ""
    
    echo -e "${YELLOW}Example 5: Append to existing tasks${NC}"
    cat << 'EOF'
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "parse_prd",
        "arguments": {
            "input": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master/.taskmaster/docs/test-project-prd.txt",
            "projectRoot": "/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master",
            "append": true,
            "numTasks": "5",
            "force": true
        }
    },
    "id": 5
}
EOF
    echo ""
}

# Function to show how to test with MCP Inspector
show_mcp_inspector_instructions() {
    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}Testing with MCP Inspector${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""
    
    echo -e "${YELLOW}Step 1: Start the MCP server${NC}"
    echo -e "${YELLOW}  cd /home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master${NC}"
    echo -e "${YELLOW}  npm run mcp-server${NC}"
    echo ""
    
    echo -e "${YELLOW}Step 2: Open MCP Inspector in your browser${NC}"
    echo -e "${YELLOW}  http://localhost:6274${NC}"
    echo ""
    
    echo -e "${YELLOW}Step 3: Find and test the parse_prd tool${NC}"
    echo -e "${YELLOW}  - Scroll down to find 'parse_prd' in the tools list${NC}"
    echo -e "${YELLOW}  - Click on the tool to expand it${NC}"
    echo -e "${YELLOW}  - Fill in the required parameters:${NC}"
    echo -e "${YELLOW}    * input: Path to your PRD file${NC}"
    echo -e "${YELLOW}    * projectRoot: Absolute path to your project${NC}"
    echo -e "${YELLOW}  - Optional parameters:${NC}"
    echo -e "${YELLOW}    * output: Output path for tasks.json${NC}"
    echo -e "${YELLOW}    * numTasks: Number of tasks to generate (default: 10)${NC}"
    echo -e "${YELLOW}    * tag: Tag context for the project${NC}"
    echo -e "${YELLOW}    * force: Overwrite existing file (default: false)${NC}"
    echo -e "${YELLOW}    * research: Enable research mode (default: false)${NC}"
    echo -e "${YELLOW}    * append: Append to existing tasks (default: false)${NC}"
    echo -e "${YELLOW}  - Click 'Call Tool' to execute${NC}"
    echo ""
}

# Function to show how to test with curl (for advanced users)
show_curl_testing() {
    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}Testing with curl (Advanced)${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""
    
    echo -e "${YELLOW}Note: This requires the MCP server to be running with HTTP transport${NC}"
    echo -e "${YELLOW}The default stdio transport doesn't support curl directly${NC}"
    echo ""
    
    echo -e "${YELLOW}To test with curl, you would need to:${NC}"
    echo -e "${YELLOW}  1. Modify the MCP server to use HTTP transport${NC}"
    echo -e "${YELLOW}  2. Send POST requests to the HTTP endpoint${NC}"
    echo -e "${YELLOW}  3. Parse the JSON-RPC responses${NC}"
    echo ""
    
    echo -e "${YELLOW}Example (if HTTP transport was enabled):${NC}"
    cat << 'EOF'
curl -X POST http://localhost:3000 \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
      "name": "parse_prd",
      "arguments": {
        "input": "/path/to/prd.txt",
        "projectRoot": "/path/to/project"
      }
    },
    "id": 1
  }'
EOF
    echo ""
}

# Main execution
echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Test PRD Files Created${NC}"
echo -e "${BLUE}==========================================${NC}"
echo ""
echo -e "${GREEN}✓ Created test PRD files:${NC}"
echo -e "${GREEN}  - ${DOCS_DIR}/test-project-prd.txt${NC}"
echo -e "${GREEN}  - ${DOCS_DIR}/api-service-prd.txt${NC}"
echo ""

show_tool_call_examples
show_mcp_inspector_instructions
show_curl_testing

echo -e "${BLUE}==========================================${NC}"
echo -e "${BLUE}Summary${NC}"
echo -e "${BLUE}==========================================${NC}"
echo ""
echo -e "${GREEN}Test script completed!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "${YELLOW}  1. Run 'npm run mcp-server' to start the MCP server${NC}"
echo -e "${YELLOW}  2. Open http://localhost:6274 in your browser${NC}"
echo -e "${YELLOW}  3. Test the parse_prd tool with the examples above${NC}"
echo ""
echo -e "${YELLOW}Or use the test script:${NC}"
echo -e "${YELLOW}  bash test-parse-prd-tool.sh${NC}"
echo ""
