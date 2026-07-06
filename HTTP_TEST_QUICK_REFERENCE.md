# HTTP Test Scripts - Quick Reference

## Available Scripts

| Script | Size | Purpose |
|--------|------|---------|
| `test-parse-prd-http.sh` | 3.8 KB | Test parse_prd via HTTP |
| `test-parse-prd-http-with-tag.sh` | 4.0 KB | Test parse_prd with tag via HTTP |
| `test-http-suite.sh` | 8.4 KB | Comprehensive HTTP test suite |

## Quick Start

### 1. Start Server
```bash
npm run mcp-server:http
```

### 2. Run Test
```bash
./test-parse-prd-http.sh
```

### 3. Run Full Suite
```bash
./test-http-suite.sh
```

## Environment Variables

```bash
MCP_HOST=localhost    # Server host
MCP_PORT=3000         # Server port
MCP_ENDPOINT=/mcp     # HTTP endpoint
```

## HTTP Request Format

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"parse_prd","arguments":{...}},"id":1}'
```

## MCP Protocol Compliance

All scripts follow the **MCP Streamable HTTP transport specification**:

- ✅ JSON-RPC 2.0 format
- ✅ `initialize` with `protocolVersion`
- ✅ `notifications/initialized` notification
- ✅ Proper headers (`Content-Type`, `Accept`)
- ✅ Single `/mcp` endpoint
- ✅ Response validation

## Test Coverage

### parse_prd Tests
- ✅ Basic parse_prd functionality
- ✅ Tag-specific operations
- ✅ File parsing
- ✅ Task generation

### Full Suite Tests (15+ tools)
- ✅ initialize
- ✅ notifications/initialized
- ✅ tools/list
- ✅ parse_prd
- ✅ get_tasks
- ✅ get_task
- ✅ next_task
- ✅ set_task_status
- ✅ add_subtask
- ✅ update_subtask
- ✅ update_task
- ✅ add_task
- ✅ list_tags

## Troubleshooting

### Server not found
```bash
npm run mcp-server:http
```

### Custom port
```bash
MCP_PORT=8080 ./test-http-suite.sh
```

## Comparison with STDIO

| Feature | STDIO | HTTP |
|---------|-------|------|
| Transport | stdin/stdout | HTTP |
| Server | Auto | Manual |
| Config Override | ❌ | ✅ |
| Remote | ❌ | ✅ |

## Documentation

- `HTTP_TEST_SCRIPTS.md` - Full documentation
- `HTTP_TEST_SCRIPTS_SUMMARY.md` - Implementation summary

## License

MIT with Commons Clause
