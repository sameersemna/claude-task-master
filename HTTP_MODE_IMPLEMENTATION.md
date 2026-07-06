# HTTP Mode Implementation for Task Master MCP Server

## Overview

This document describes the implementation of HTTP mode transport for the Task Master MCP server, along with config override support via HTTP headers.

## Changes Made

### 1. Server Transport Configuration (`mcp-server/src/index.js`)

**Added:**
- Environment variable configuration for transport mode
- Support for both `stdio` and `httpStream` transports
- Configurable HTTP options: port, host, endpoint, basePath, stateless mode, CORS, SSL

**Key Functions:**
- `applyConfigOverrides(session)` - Extracts config overrides from session headers
- Modified `start()` method to support both transport modes
- Config override handler registered for HTTP connections

### 2. Config Override Support (`apps/mcp/src/shared/utils.ts`)

**Added:**
- `getConfigOverridesFromSession(session)` - Extracts `X-TaskMaster-Config` header from session
- Modified `withToolContext()` to pass config overrides to `createTmCore()`

**How It Works:**
1. Client sends `X-TaskMaster-Config` header with JSON config
2. Server extracts config from session headers
3. Config overrides are passed to `createTmCore()` via `configuration` option
4. TmCore merges overrides with existing config

### 3. Package.json Scripts

**Added:**
- `mcp-server:http` - Run server in HTTP mode on port 3000
- `mcp-server:dev` - Run development server in HTTP mode

### 4. Documentation Updates

**Updated:**
- `README-task-master.md` - Added HTTP mode usage and config override examples
- `docs/configuration.md` - Added transport configuration and multi-tenant setup guide

## Usage

### Starting HTTP Server

```bash
# Default HTTP mode on port 3000
npm run mcp-server:http

# Custom configuration
MCP_TRANSPORT=httpStream MCP_PORT=8080 MCP_HOST=0.0.0.0 npm run mcp-server
```

### Config Override via Headers

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "X-TaskMaster-Config: {\"models\":{\"main\":{\"modelId\":\"gpt-4o\"}}}" \
  -d '{"method":"initialize","params":{"capabilities":{},"clientInfo":{"name":"test","version":"1.0"},"protocolVersion":"2024-11-05"}}'
```

### FastMCP Client Example

```typescript
import { Client } from 'fastmcp';
import { StreamableHTTPClientTransport } from '@modelcontextprotocol/sdk/client/streamableHttp.js';

const transport = new StreamableHTTPClientTransport(
  new URL('http://localhost:3000/mcp'),
  {
    headers: {
      'X-TaskMaster-Config': JSON.stringify({
        models: {
          main: {
            provider: 'openai',
            modelId: 'gpt-4o'
          }
        }
      })
    }
  }
);

const client = new Client(
  { name: 'my-client', version: '1.0' },
  { capabilities: {} }
);

await client.connect(transport);
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `MCP_TRANSPORT` | Transport mode: `stdio` or `httpStream` | `stdio` |
| `MCP_PORT` | HTTP server port | `3000` |
| `MCP_HOST` | HTTP server host | `0.0.0.0` |
| `MCP_ENDPOINT` | HTTP endpoint path | `/mcp` |
| `MCP_BASE_PATH` | Base path for routes | (none) |
| `MCP_STATELESS` | Enable stateless mode | `false` |
| `MCP_CORS` | Enable CORS | `true` |
| `MCP_SSL_CERT` | SSL certificate file path | (none) |
| `MCP_SSL_KEY` | SSL private key file path | (none) |
| `MCP_SSL_CA` | SSL CA certificate file path | (none) |

## Multi-Tenant Configuration

HTTP mode with config overrides enables multi-tenant setups:

1. **Different AI Models per Client**: Each client can use different providers/models
2. **Custom Logging Levels**: Debug mode for specific clients
3. **Project-Specific Settings**: Different defaults per client
4. **Stateless Mode**: Different rate limits per client

## Backward Compatibility

- STDIO mode remains the default and fully functional
- No breaking changes to existing functionality
- Config overrides are optional and only apply in HTTP mode

## Testing

To test the implementation:

```bash
# Build the project
npm run build

# Start HTTP server
npm run mcp-server:http

# Test with curl
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "X-TaskMaster-Config: {\"global\":{\"logLevel\":\"debug\"}}" \
  -d '{"method":"initialize","params":{"capabilities":{},"clientInfo":{"name":"test","version":"1.0"},"protocolVersion":"2024-11-05"}}'
```

## Files Modified

1. `mcp-server/src/index.js` - HTTP transport + config override handler
2. `apps/mcp/src/shared/utils.ts` - Config override extraction and passing to tmCore
3. `package.json` - New npm scripts for HTTP mode
4. `README-task-master.md` - Documentation for HTTP mode
5. `docs/configuration.md` - Transport and config override documentation

## Build Status

✅ Build successful
✅ Syntax check passed
✅ No breaking changes
