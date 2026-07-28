import path from 'node:path';

const SECRET_PATTERNS = [
  /(\b(?:api[_-]?key|token|secret|password)\b\s*[:=]\s*)([^\s,;]+)/gi,
  /(\bauthorization\b\s*[:=]\s*)(bearer\s+)?([^\s,;]+)/gi,
  /\b(sk-[A-Za-z0-9]+)/g,
  /(\bBearer\s+)([A-Za-z0-9._~+/-]+=*)/gi
];

const DEFAULT_PORT = 3000;
const DEFAULT_MAX_REQUEST_BYTES = 1024 * 1024;

function parsePort(value, fallback = DEFAULT_PORT) {
  const parsed = Number.parseInt(value ?? '', 10);
  if (Number.isInteger(parsed) && parsed > 0 && parsed <= 65535) {
    return parsed;
  }
  return fallback;
}

function parseMaxRequestBytes(value, fallback = DEFAULT_MAX_REQUEST_BYTES) {
  const parsed = Number.parseInt(value ?? '', 10);
  if (Number.isInteger(parsed) && parsed > 0) {
    return parsed;
  }
  return fallback;
}

function normalizeEndpoint(value) {
  const raw = (value ?? '/mcp').trim();
  if (!raw) {
    return '/mcp';
  }
  return raw.startsWith('/') ? raw : `/${raw}`;
}

function normalizeBasePath(value) {
  const raw = (value ?? '').trim();
  if (!raw) {
    return '';
  }
  return raw.startsWith('/') ? raw : `/${raw}`;
}

function parseAllowedOrigins(value) {
  if (!value) {
    return [];
  }

  return value
    .split(',')
    .map((entry) => entry.trim())
    .filter(Boolean)
    .map((entry) => {
      const parsed = new URL(entry);
      return parsed.origin;
    });
}

export function normalizeTransportConfiguration(env = process.env) {
  const transportType = (env.MCP_TRANSPORT || 'stdio').trim().toLowerCase();
  const normalizedTransport = transportType === 'httpstream' ? 'httpStream' : transportType;

  return {
    transportType: normalizedTransport === 'httpstream' ? 'httpStream' : normalizedTransport,
    port: parsePort(env.MCP_PORT, DEFAULT_PORT),
    host: (env.MCP_HOST || '0.0.0.0').trim() || '0.0.0.0',
    endpoint: normalizeEndpoint(env.MCP_ENDPOINT),
    basePath: normalizeBasePath(env.MCP_BASE_PATH),
    stateless: env.MCP_STATELESS === 'true',
    cors: env.MCP_CORS !== 'false',
    allowedOrigins: parseAllowedOrigins(env.MCP_ALLOWED_ORIGINS),
    maxRequestBytes: parseMaxRequestBytes(env.MCP_MAX_REQUEST_BYTES)
  };
}

export function resolveSafePath(inputPath, trustedRoot = process.cwd()) {
  if (typeof inputPath !== 'string' || inputPath.trim() === '') {
    throw new Error('Path input is required');
  }

  const resolvedTrustedRoot = path.resolve(trustedRoot);
  const absoluteCandidate = path.isAbsolute(inputPath)
    ? path.resolve(inputPath)
    : path.resolve(resolvedTrustedRoot, inputPath);
  const relativePath = path.relative(resolvedTrustedRoot, absoluteCandidate);

  if (relativePath.startsWith('..') || path.isAbsolute(relativePath)) {
    throw new Error(
      `Resolved path ${absoluteCandidate} is outside the trusted root ${resolvedTrustedRoot}`
    );
  }

  return absoluteCandidate;
}

export function sanitizeErrorMessage(message) {
  if (typeof message !== 'string' || !message) {
    return message;
  }

  return SECRET_PATTERNS.reduce((sanitized, pattern) => {
    return sanitized.replace(pattern, (match, ...groups) => {
      if (pattern === SECRET_PATTERNS[0]) {
        return `${groups[0]}[REDACTED]`;
      }
      if (pattern === SECRET_PATTERNS[1]) {
        return '[REDACTED]';
      }
      if (pattern === SECRET_PATTERNS[2]) {
        return `${groups[0]}${groups[1] || ''}[REDACTED]`;
      }
      if (pattern === SECRET_PATTERNS[3]) {
        return `${groups[0]}[REDACTED]`;
      }
      return '[REDACTED]';
    });
  }, message);
}
