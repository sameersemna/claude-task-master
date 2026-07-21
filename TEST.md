## How to Test parse_prd Tool

### Option 1: Using MCP Inspector (Recommended)

```bash
# 1. Start the MCP server
cd /home/sameer/Shared/Sync/Private/Apps/services/mcp/claude-task-master
npm run mcp-server

# 2. Open MCP Inspector in browser
# http://localhost:6274

# 3. Find 'parse_prd' in tools list and click it
```

### Option 2: Using Test Scripts

```bash
# Basic test
bash test-parse-prd.sh 

# Advanced test
bash test-parse-prd-with-tag.sh 
```

---

## parse_prd Tool Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `input` | Yes | Path to PRD file (.txt, .md) |
| `projectRoot` | Yes | Absolute path to project directory |
| `output` | No | Output path for tasks.json |
| `numTasks` | No | Number of tasks to generate (default: 10) |
| `tag` | No | Tag context for the project |
| `force` | No | Overwrite existing file (default: false) |
| `research` | No | Enable research mode (default: false) |
| `append` | No | Append to existing tasks (default: false) |

---

## Example Tool Call

```json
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
```

## CURL

```bash
curl -v -X POST http://promaxgb10-6116:11434/api/chat -H "Content-Type: application/json" -d '{
  "model": "gemma4:31b",
  "messages": [{"role": "user", "content": "Generate 5 tasks for a simple Node.js project with Feature A and Feature B. Return as JSON array with id, title, description, details, testStrategy, priority, dependencies, status fields."}],
  "stream": false,
  "format": "json"
}' 2>&1 | head -100
```

### HTTP Usage

```bash
# Start server in HTTP mode
npm run mcp-server:http
MCP_TRANSPORT=httpStream MCP_PORT=11407 MCP_HOST=0.0.0.0 npm run mcp-server

# Run parse_prd test
./test-parse-prd-http.sh

# Run full test suite
./test-http-suite.sh

# With custom configuration
MCP_HOST=localhost MCP_PORT=11407 ./test-http-suite.sh
```


sudo ss -tulpn | grep LISTEN | sort -V -k 5
sudo lsof -i -P -n | grep LISTEN | sort -V -k 9

sudo ss -tulpn | grep LISTEN | sort -t: -k2 -n
sudo lsof -i -P -n | grep LISTEN | sort -t: -k2 -n

sudo ss -tulpn | grep LISTEN | awk '{split($5, a, ":"); if (a[length(a)] >= 80) print}' | sort -t: -k2 -n
sudo lsof -i -P -n | grep LISTEN | awk -F: '$2 >= 80' | sort -t: -k2 -n
sudo lsof -i -P -n | grep LISTEN | awk -F: '{split($0, a, ":"); gsub(/[ \t\r\n\(\)LISTEN]/, "", a[length(a)]); if (a[length(a)] >= 80) print}' | sort -t: -k2 -n

sudo ss -tulpn | grep LISTEN | awk '{ n=split($5, a, ":"); port=a[n]; if (port >= 80) print port, $0 }' | sort -n | cut -d' ' -f2-
sudo lsof -i -P -n | grep LISTEN | awk '{ n=split($(NF-1), a, ":"); if (a[n] >= 80) print a[n], $0 }' | sort -n | cut -d' ' -f2-

/home/sameer/.n/n/versions/node/26.3.0/bin/node
/home/sameer/.n/n/versions/node/26.3.0/bin/npm


sudo systemctl stop mcp-task-master.service
sudo rm ./service.log
sudo cp ./mcp-task-master.service /etc/systemd/system/mcp-task-master.service
sudo systemctl daemon-reload
sudo systemctl enable mcp-task-master.service
sudo systemctl start mcp-task-master.service
sudo systemctl status mcp-task-master.service
journalctl -u mcp-task-master.service -f
