#!/usr/bin/env python3
"""
MCP HTTP client helper for test scripts.
Handles SSE (Server-Sent Events) responses and session management properly.
"""
import json
import sys
import urllib.request
import urllib.error


def mcp_request(host, port, endpoint, request_body, session_id=None, capture_session=False):
    """Make an MCP HTTP request and return the JSON response."""
    url = f"http://{host}:{port}{endpoint}"
    data = json.dumps(request_body).encode('utf-8')
    
    headers = {
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream, application/json',
    }
    
    if session_id:
        headers['Mcp-Session-Id'] = session_id
    
    req = urllib.request.Request(url, data=data, headers=headers, method='POST')
    
    try:
        with urllib.request.urlopen(req, timeout=120) as response:
            # Extract session ID from headers if needed
            new_session_id = response.headers.get('Mcp-Session-Id') or response.headers.get('mcp-session-id')
            
            # Read response body
            body = response.read().decode('utf-8')
            
            # Parse SSE response - extract JSON from "data: {...}" line
            json_response = None
            for line in body.split('\n'):
                if line.startswith('data: '):
                    try:
                        json_response = json.loads(line[6:])
                        break
                    except json.JSONDecodeError:
                        continue
            
            # If SSE parsing failed, try raw JSON
            if json_response is None:
                try:
                    json_response = json.loads(body)
                except json.JSONDecodeError:
                    # Empty response (202 Accepted for notifications)
                    return None, new_session_id
            
            return json_response, new_session_id
    
    except urllib.error.HTTPError as e:
        body = e.read().decode('utf-8', errors='replace')
        new_session_id = e.headers.get('Mcp-Session-Id') or e.headers.get('mcp-session-id')
        
        try:
            error_response = json.loads(body)
            return error_response, new_session_id
        except json.JSONDecodeError:
            return {"error": {"message": body}}, new_session_id


def main():
    if len(sys.argv) < 4:
        print("Usage: mcp_client.py <host> <port> <action> [session_file]", file=sys.stderr)
        print("Actions: init, notify, tools_list, tool_call", file=sys.stderr)
        sys.exit(1)
    
    host = sys.argv[1]
    port = int(sys.argv[2])
    action = sys.argv[3]
    session_file = sys.argv[4] if len(sys.argv) > 4 else None
    
    # Read session ID from file if available
    session_id = None
    if session_file:
        try:
            with open(session_file, 'r') as f:
                session_id = f.read().strip()
        except FileNotFoundError:
            pass
    
    endpoint = '/mcp'
    
    if action == 'init':
        request = {
            "jsonrpc": "2.0",
            "method": "initialize",
            "params": {
                "protocolVersion": "2024-11-05",
                "capabilities": {},
                "clientInfo": {"name": "http-test-suite", "version": "1.0.0"}
            },
            "id": 1
        }
        response, new_session_id = mcp_request(host, port, endpoint, request, capture_session=True)
        
        # Save session ID to file
        if new_session_id and session_file:
            with open(session_file, 'w') as f:
                f.write(new_session_id)
        
        print(json.dumps(response))
    
    elif action == 'notify':
        request = {
            "jsonrpc": "2.0",
            "method": "notifications/initialized"
        }
        mcp_request(host, port, endpoint, request, session_id=session_id)
        print("ok")
    
    elif action == 'tools_list':
        request = {
            "jsonrpc": "2.0",
            "method": "tools/list",
            "params": {},
            "id": 2
        }
        response, _ = mcp_request(host, port, endpoint, request, session_id=session_id)
        print(json.dumps(response))
    
    elif action == 'tool_call':
        # Read tool name and arguments from stdin
        if len(sys.argv) < 6:
            print("Usage: mcp_client.py <host> <port> tool_call <session_file> <tool_name> [json_args]", file=sys.stderr)
            sys.exit(1)
        
        tool_name = sys.argv[5]
        args = {}
        if len(sys.argv) > 6:
            try:
                args = json.loads(sys.argv[6])
            except json.JSONDecodeError:
                pass
        
        request = {
            "jsonrpc": "2.0",
            "method": "tools/call",
            "params": {
                "name": tool_name,
                "arguments": args
            },
            "id": 3
        }
        response, _ = mcp_request(host, port, endpoint, request, session_id=session_id)
        print(json.dumps(response))
    
    else:
        print(f"Unknown action: {action}", file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()
