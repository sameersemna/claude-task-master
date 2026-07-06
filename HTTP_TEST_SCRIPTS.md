# HTTP Test Scripts for Task Master MCP Server

This directory contains test scripts for verifying the Task Master MCP server functionality via HTTP requests.

## Available Scripts

### 1. `test-parse-prd-http.sh`
Tests the `parse_prd` tool via HTTP requests.

**Usage:**
```bash
./test-parse-prd-http.sh
```

**What it does:**
- Starts the MCP server in HTTP mode (if not already running)
- Creates a test PRD file
- Makes HTTP POST requests to the `/mcp` endpoint
- Tests the `parse_prd` tool
- Displays the response
- Cleans up

**MCP Protocol Compliance:**
- Properly initializes server with `initialize` request
- Sends `notifications/initialized` notification
- Uses JSON-RPC 2.0 format
- Includes `protocolVersion` in initialize request
- Validates JSON responses

### 2. `test-parse-prd-http-with-tag.sh`
Tests the `parse_prd` tool with a specific tag via HTTP requests.

**Usage:**
```bash
./test-parse-prd-http-with-tag.sh
```

**What it does:**
- Same as `test-parse-prd-http.sh` but with tag support
- Tests tag-specific operations
- Uses a different tag name for isolation

### 3. `test-http-suite.sh`
Comprehensive test suite that tests multiple MCP tools via HTTP.

**Usage:**
```bash
./test-http-suite.sh
```

**What it does:**
- Tests all major MCP tools:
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
- Provides detailed test results
- Reports pass/fail counts

## MCP Protocol Compliance

All scripts follow the **MCP Streamable HTTP transport specification**:

### Required Protocol Elements
- ✅ JSON-RPC 2.0 message format
- ✅ `initialize` request with `protocolVersion`
- ✅ `notifications/initialized` notification
- ✅ Proper `Content-Type: application/json` headers
- ✅ Proper `Accept: application/json` headers
- ✅ Single `/mcp` endpoint for all requests
- ✅ HTTP POST for requests
- ✅ JSON-RPC response validation

### Request Format
```json
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "tool_name",
        "arguments": {
            "param1": "value1",
            "param2": "value2"
        }
    },
    "id": "request_id"
}
```

### Response Format
```json
{
    "jsonrpc": "2.0",
    "result": { ... },
    "id": "request_id"
}
```

### Error Response Format
```json
{
    "jsonrpc": "2.0",
    "error": {
        "code": -32600,
        "message": "Invalid Request"
    },
    "id": "request_id"
}
```

## HTTP Request Format

All scripts use the JSON-RPC 2.0 format over HTTP:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc": "2.0", "method": "tools/call", ...}'
```

## HTTP Request Format

All scripts use the JSON-RPC 2.0 format over HTTP:

```json
{
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
        "name": "tool_name",
        "arguments": {
            "param1": "value1",
            "param2": "value2"
        }
    },
    "id": "request_id"
}
```

**HTTP Request:**
```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc": "2.0", "method": "tools/call", ...}'
```

## Testing with Config Overrides

To test config overrides via HTTP headers:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "X-TaskMaster-Config: {\"models\":{\"main\":{\"modelId\":\"gpt-4o\"}}}" \
  -d '{"jsonrpc": "2.0", "method": "tools/call", ...}'
```

## Running Tests

### Prerequisites

Before running the tests, ensure the MCP server is running in HTTP mode:

```bash
# Start the server in HTTP mode
npm run mcp-server:http

# Or with custom configuration
MCP_TRANSPORT=httpStream MCP_PORT=8080 npm run mcp-server
```

### Run a specific test:
```bash
./test-parse-prd-http.sh
./test-parse-prd-http-with-tag.sh
```

### Run the full test suite:
```bash
./test-http-suite.sh
```

### Run with custom configuration:
```bash
MCP_HOST=localhost MCP_PORT=8080 MCP_ENDPOINT=/mcp ./test-http-suite.sh
```

## Prerequisites

- Node.js 14.0.0 or higher
- Task Master MCP server built (`npm run build`)
- Server running in HTTP mode (`npm run mcp-server:http`)

## Troubleshooting

### Server not found
If the test script can't connect to the server:
1. Start the server: `npm run mcp-server:http`
2. Check the server is running: `curl http://localhost:3000/health`
3. Check the server logs: `/tmp/mcp-server.log`

### Test failures
- Check the server logs for errors
- Verify the PRD file exists
- Ensure the project has write permissions
- Check that the tag doesn't already exist (or use `force: true`)

### Port already in use
If port 3000 is already in use:
```bash
MCP_PORT=8080 ./test-http-suite.sh
```

## Test Output

Tests provide detailed output including:
- Test name and status (PASSED/FAILED)
- HTTP request details
- Response body
- Error messages (if any)
- Summary with pass/fail counts

## CI/CD Integration

These scripts can be integrated into CI/CD pipelines:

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
        
      - name: Run HTTP tests
        run: ./test-http-suite.sh
```

## Contributing

To add new test scripts:
1. Follow the same structure as existing scripts
2. Use consistent naming: `test-<tool-name>-http.sh`
3. Include proper error handling
4. Add cleanup logic
5. Document in this README

## License

MIT with Commons Clause - See [LICENSE](../LICENSE) for details.
