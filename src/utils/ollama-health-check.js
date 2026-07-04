/**
 * ollama-health-check.js
 * Utility to check if an Ollama server is reachable and healthy.
 * Used by the AI service layer to determine if Ollama can be used as a
 * first-class provider, bypassing the need for paid API keys.
 */

import http from 'http';
import https from 'https';

/**
 * Normalize an Ollama base URL to ensure consistent format.
 * Handles both 'http://host:port' and 'http://host:port/api' formats.
 * 
 * IMPORTANT: ollama-ai-provider-v2 expects the baseURL to include /api suffix
 * (default: http://127.0.0.1:11434/api). This function ensures the /api suffix
 * is always present so that when the provider appends paths like /chat or /generate,
 * the final URL is correct (e.g., http://host:port/api/chat).
 *
 * @param {string} baseURL - The raw base URL from config
 * @returns {string} Normalized base URL with /api suffix (e.g., 'http://localhost:11434/api')
 */
function normalizeOllamaBaseURL(baseURL) {
	// Remove trailing slashes first
	let cleaned = baseURL.replace(/\/+$/, '');

	// Ensure /api suffix is present (ollama-ai-provider-v2 expects this)
	if (!cleaned.endsWith('/api')) {
		cleaned = cleaned + '/api';
	}

	return cleaned;
}

/**
 * Export the normalization function for testing purposes
 */
export { normalizeOllamaBaseURL };

/**
 * @typedef {Object} OllamaHealthResult
 * @property {boolean} healthy - Whether the Ollama server is reachable
 * @property {string[]} [models] - List of available model names (if healthy)
 * @property {string} [error] - Error message (if not healthy)
 */

// Cache the health check result to avoid repeated network calls
// during a single operation (e.g., parse_prd tries main, fallback, research)
let cachedResult = null;
let cacheTimestamp = 0;
const CACHE_TTL_MS = 30_000; // 30 seconds

/**
 * Check if an Ollama server is healthy and reachable.
 * Results are cached for 30 seconds to avoid repeated network calls.
 *
 * @param {string} [baseURL='http://localhost:11434'] - The Ollama server base URL
 * @param {boolean} [forceRefresh=false] - Force a fresh health check, bypassing cache
 * @returns {Promise<OllamaHealthResult>} Health check result
 */
export async function checkOllamaHealth(
	baseURL = 'http://localhost:11434',
	forceRefresh = false
) {
	// Return cached result if still valid
	if (
		!forceRefresh &&
		cachedResult &&
		Date.now() - cacheTimestamp < CACHE_TTL_MS
	) {
		return cachedResult;
	}

	try {
		// Normalize the URL to handle both 'http://host:port' and 'http://host:port/api' formats
		const normalizedBaseURL = normalizeOllamaBaseURL(baseURL);
		const url = new URL(normalizedBaseURL);
		const isHttps = url.protocol === 'https:';
		const port = url.port || (isHttps ? 443 : 80);

		const result = await new Promise((resolve) => {
			const options = {
				hostname: url.hostname,
				port: parseInt(port, 10),
				path: '/api/tags', // Always use /api/tags - the standard Ollama endpoint
				method: 'GET',
				headers: { Accept: 'application/json' },
				timeout: 5000 // 5 second timeout for health check
			};

			const requestLib = isHttps ? https : http;
			const req = requestLib.request(options, (res) => {
				let data = '';
				res.on('data', (chunk) => {
					data += chunk;
				});
				res.on('end', () => {
					if (res.statusCode === 200) {
						try {
							const parsed = JSON.parse(data);
							const models = (parsed.models || []).map(
								(m) => m.name || m.model
							);
							resolve({ healthy: true, models });
						} catch {
							resolve({
								healthy: false,
								error: 'Failed to parse Ollama response'
							});
						}
					} else {
						resolve({
							healthy: false,
							error: `Ollama returned status ${res.statusCode}`
						});
					}
				});
			});

			req.on('error', (e) => {
				resolve({
					healthy: false,
					error: `Cannot reach Ollama server: ${e.message}`
				});
			});

			req.on('timeout', () => {
				req.destroy();
				resolve({
					healthy: false,
					error: 'Ollama health check timed out'
				});
			});

			req.end();
		});

		// Cache the result
		cachedResult = result;
		cacheTimestamp = Date.now();

		return result;
	} catch (e) {
		const errorResult = {
			healthy: false,
			error: `Invalid Ollama base URL: ${e.message}`
		};
		cachedResult = errorResult;
		cacheTimestamp = Date.now();
		return errorResult;
	}
}

/**
 * Clear the cached health check result.
 * Useful for testing or when the Ollama server state changes.
 */
export function clearOllamaHealthCache() {
	cachedResult = null;
	cacheTimestamp = 0;
}
