#!/bin/bash

# Direct test script for parse_prd MCP tool
# This script makes actual JSON-RPC calls to the MCP server via stdio

set -e

echo "=========================================="
echo "Direct parse_prd MCP Tool Testing"
echo "=========================================="
echo ""

# Configuration
PROJECT_ROOT="/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master"
DOCS_DIR=".taskmaster/docs"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

# Create test directory and PRD file
echo -e "${BLUE}Setting up test environment...${NC}"
mkdir -p "${PROJECT_ROOT}/${DOCS_DIR}"

cat > "${PROJECT_ROOT}/${DOCS_DIR}/simple-test-prd.txt" << 'PRDEOF'
# Simple Test Project

## Features
- Feature A
- Feature B

## Requirements
- Use Node.js
- Include tests
PRDEOF

echo -e "${GREEN}✓ Created test PRD file${NC}"
echo ""

# Create Node.js helper script
cat > /tmp/mcp-tester.mjs << 'NODESCRIPT'
import { spawn } from 'child_process';
import { join } from 'path';

const projectRoot = process.argv[2] || '/home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master';
const prdPath = process.argv[3] || join(projectRoot, '.taskmaster/docs/simple-test-prd.txt');
const numTasks = process.argv[4] || '5';
const tag = process.argv[5] || 'test';

const server = spawn('node', [join(projectRoot, 'dist/mcp-server.js')], {
    stdio: ['pipe', 'pipe', 'inherit'],
    env: { ...process.env, TASKMASTER_DEBUG: 'true', TASKMASTER_LOG_LEVEL: 'debug' }
});

function sendRequest(request) {
    return new Promise((resolve, reject) => {
        const requestId = request.id || Math.random().toString(36).substr(2, 9);
        const requestObj = { ...request, id: requestId };
        server.stdin.write(JSON.stringify(requestObj) + '\n');
        
        const responseHandler = (data) => {
            for (const line of data.toString().split('\n').filter(l => l.trim())) {
                try {
                    const response = JSON.parse(line);
                    if (response.id === requestId) {
                        server.stdout.off('data', responseHandler);
                        resolve(response);
                        return;
                    }
                    if (response.method === 'notifications/message') {
                        console.log(`[INFO] ${response.params.data.message}`);
                    }
                } catch (e) {}
            }
        };
        server.stdout.on('data', responseHandler);
        setTimeout(() => { server.stdout.off('data', responseHandler); reject(new Error('Timeout')); }, 180000);
    });
}

async function main() {
    try {
        console.log('\n--- Initializing ---');
        await sendRequest({ jsonrpc: '2.0', method: 'initialize', params: { protocolVersion: '2024-11-05', capabilities: {}, clientInfo: { name: 'test', version: '1.0.0' } } });
        server.stdin.write(JSON.stringify({ jsonrpc: '2.0', method: 'notifications/initialized' }) + '\n');
        
        console.log('\n--- Listing Tools ---');
        const listResult = await sendRequest({ jsonrpc: '2.0', method: 'tools/list' });
        console.log(`Tools: ${listResult.result.tools.map(t => t.name).join(', ')}`);
        
        console.log('\n--- Calling parse_prd ---');
        const result = await sendRequest({
            jsonrpc: '2.0',
            method: 'tools/call',
            params: {
                name: 'parse_prd',
                arguments: { input: prdPath, projectRoot: projectRoot, numTasks: numTasks, tag: tag, force: true }
            }
        });
        
        console.log('\n--- Result ---');
        console.log(JSON.stringify(result, null, 2));
        
        server.stdin.end();
        server.kill();
        process.exit(0);
    } catch (error) {
        console.error('Error:', error.message);
        server.kill();
        process.exit(1);
    }
}

main();
NODESCRIPT

echo -e "${BLUE}Running parse_prd test...${NC}"
node /tmp/mcp-tester.mjs "$PROJECT_ROOT" "${DOCS_DIR}/simple-test-prd.txt" "5" "test"
rm -f /tmp/mcp-tester.mjs

echo ""
echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}Test completed!${NC}"
echo -e "${GREEN}==========================================${NC}"
