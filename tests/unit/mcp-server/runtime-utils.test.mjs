import test from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { normalizeTransportConfiguration, resolveSafePath, sanitizeErrorMessage } from '../../../mcp-server/src/runtime.js';

test('normalizeTransportConfiguration defaults to stdio and sane HTTP settings', () => {
  const config = normalizeTransportConfiguration({
    MCP_PORT: '70000',
    MCP_HOST: '0.0.0.0',
    MCP_ENDPOINT: 'mcp',
    MCP_BASE_PATH: '/issuer',
    MCP_CORS: 'false',
    MCP_MAX_REQUEST_BYTES: 'not-a-number'
  });

  assert.equal(config.transportType, 'stdio');
  assert.equal(config.port, 3000);
  assert.equal(config.host, '0.0.0.0');
  assert.equal(config.endpoint, '/mcp');
  assert.equal(config.basePath, '/issuer');
  assert.equal(config.cors, false);
  assert.equal(config.maxRequestBytes, 1048576);
});

test('normalizeTransportConfiguration accepts httpStream overrides', () => {
  const config = normalizeTransportConfiguration({
    MCP_TRANSPORT: 'httpStream',
    MCP_PORT: '8080',
    MCP_HOST: '127.0.0.1',
    MCP_ENDPOINT: '/mcp',
    MCP_BASE_PATH: '',
    MCP_STATELESS: 'true',
    MCP_CORS: 'true',
    MCP_ALLOWED_ORIGINS: 'https://example.com,https://app.example.com',
    MCP_MAX_REQUEST_BYTES: '2097152'
  });

  assert.equal(config.transportType, 'httpStream');
  assert.equal(config.port, 8080);
  assert.equal(config.host, '127.0.0.1');
  assert.equal(config.endpoint, '/mcp');
  assert.equal(config.basePath, '');
  assert.equal(config.stateless, true);
  assert.deepEqual(config.allowedOrigins, [
    'https://example.com',
    'https://app.example.com'
  ]);
  assert.equal(config.maxRequestBytes, 2097152);
});

test('resolveSafePath rejects traversal outside the trusted root', () => {
  const safeRoot = path.resolve('/tmp/taskmaster-root');
  assert.throws(() => resolveSafePath('../outside', safeRoot), /outside the trusted/i);
  assert.equal(resolveSafePath('./nested', safeRoot), path.resolve(safeRoot, 'nested'));
});

test('sanitizeErrorMessage redacts secrets before surfacing them', () => {
  const message = 'Failed with apiKey=sk-test-123 and Authorization: Bearer abcdef';
  const sanitized = sanitizeErrorMessage(message);

  assert.match(sanitized, /\[REDACTED\]/);
  assert.doesNotMatch(sanitized, /sk-test-123/);
  assert.doesNotMatch(sanitized, /abcdef/);
});
