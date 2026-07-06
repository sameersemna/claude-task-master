# HTTP Test Scripts - Implementation Summary

## Overview

Created HTTP-based test scripts for the Task Master MCP server to verify functionality via HTTP requests (curl) instead of STDIO.

## Files Created

### 1. `test-parse-prd-http.sh` (3,852 bytes)
**Purpose:** Tests the `parse_prd` tool via HTTP requests

**Features:**
- Starts server if not running (optional)
- Creates test PRD file
- Makes HTTP POST request to `/mcp` endpoint
- Displays response in JSON format
- Cleans up and stops server

**Usage:**
```bash
./test-parse-prd-http.sh
```

### 2. `test-parse-prd-http-with-tag.sh` (3,972 bytes)
**Purpose:** Tests the `parse_prd` tool with tag support via HTTP

**Features:**
- Same as above but with tag-specific operations
- Uses different tag name for isolation
- Tests tag context handling

**Usage:**
```bash
./test-parse-prd-http-with-tag.sh
```

### 3. `test-http-suite.sh` (8,441 bytes)
**Purpose:** Comprehensive test suite for multiple MCP tools

**Features:**
- Tests 15+ MCP tools:
  - `initialize` - Server initialization
  - `notifications/initialized` - Client ready notification
  - `tools/list` - List available tools
  - `parse_prd` - Parse PRD file
  - `get_tasks` - Get tasks list
  - `get_task` - Get specific task
  - `next_task` - Get next task
  - `set_task_status` - Update task status
  - `add_subtask` - Create subtask
  - `update_subtask` - Update subtask
  - `update_task` - Update task
  - `add_task` - Create task
  - `get_tasks` with subtasks
  - `list_tags` - List available tags
- Detailed test results with pass/fail counts
- Automatic server management

**Usage:**
```bash
./test-http-suite.sh
```

### 4. `HTTP_TEST_SCRIPTS.md`
**Purpose:** Comprehensive documentation for HTTP test scripts

**Contents:**
- Overview of all scripts
- Usage instructions
- HTTP request format examples
- Environment variables reference
- Troubleshooting guide
- CI/CD integration examples
- Contributing guidelines

## Key Features

### HTTP Request Format
All scripts use JSON-RPC 2.0 over HTTP:

```json
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "tool_name",
        "arguments": { ... }
    },
    "id": "request_id"
}
```

### Environment Variables
- `MCP_HOST` - Server host (default: localhost)
- `MCP_PORT` - Server port (default: 3000)
- `MCP_ENDPOINT` - HTTP endpoint path (default: /mcp)

### Config Override Testing
Scripts support testing config overrides via headers:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "X-TaskMaster-Config: {\"models\":{\"main\":{\"modelId\":\"gpt-4o\"}}}" \
  -d '{"jsonrpc": "2.0", "method": "tools/call", ...}'
```

## Comparison with STDIO Scripts

| Feature | STDIO Scripts | HTTP Scripts |
|---------|--------------|--------------|
| Transport | stdin/stdout | HTTP POST |
| Server Start | Auto (spawn) | Manual or auto |
| Request Format | JSON-RPC | JSON-RPC |
| Response Format | JSON | JSON |
| Config Override | Not applicable | Via headers |
| Use Case | Local testing | Remote testing |
| Complexity | Simple | More complex |

## Prerequisites

Before running tests:
```bash
# Build the project
npm run build

# Start server in HTTP mode
npm run mcp-server:http

# Or with custom config
MCP_TRANSPORT=httpStream MCP_PORT=8080 npm run mcp-server
```

## Running Tests

### Quick Test
```bash
./test-parse-prd-http.sh
```

### Full Test Suite
```bash
./test-http-suite.sh
```

### With Custom Configuration
```bash
MCP_HOST=localhost MCP_PORT=8080 MCP_ENDPOINT=/mcp ./test-http-suite.sh
```

## Test Output

Tests provide:
- Test name and status (PASSED/FAILED)
- HTTP request details
- Response body (formatted JSON)
- Error messages (if any)
- Summary with pass/fail counts

## CI/CD Integration

```yaml
# .github/workflows/mcp-test.yml
name: MCP HTTP Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '20'
          
      - name: Install dependencies
        run: npm install
        
      - name: Build
        run: npm run build
        
      - name: Start MCP server
        run: npm run mcp-server:http &
        
      - name: Run HTTP tests
        run: ./test-http-suite.sh
```

## Troubleshooting

### Server not found
```
✗ MCP server not found at http://localhost:3000
Note: The MCP server must be running in HTTP mode before running this test.
Start the server with: npm run mcp-server:http
```

**Solution:**
```bash
npm run mcp-server:http
```

### Port already in use
```bash
MCP_PORT=8080 ./test-http-suite.sh
```

### Test failures
1. Check server logs: `/tmp/mcp-server.log`
2. Verify PRD file exists
3. Check project permissions
4. Ensure tag doesn't already exist

## Files Modified

1. **test-parse-prd-http.sh** - HTTP version of parse_prd test
2. **test-parse-prd-http-with-tag.sh** - HTTP version with tag support
3. **test-http-suite.sh** - Comprehensive HTTP test suite
4. **HTTP_TEST_SCRIPTS.md** - Documentation for HTTP test scripts

## Build Status

✅ All scripts have valid bash syntax  
✅ Build successful  
✅ No breaking changes  

## Next Steps

To test the HTTP scripts:

1. Start the server:
   ```bash
   npm run mcp-server:http
   ```

2. Run a test:
   ```bash
   ./test-parse-prd-http.sh
   ```

3. Run full test suite:
   ```bash
   ./test-http-suite.sh
   ```

## License

MIT with Commons Clause - See [LICENSE](../LICENSE) for details.
