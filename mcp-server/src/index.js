import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import * as Sentry from '@sentry/node';
import dotenv from 'dotenv';
import { FastMCP } from 'fastmcp';
import packageJson from '../../package.json' with { type: 'json' };
import ProviderRegistry from '../../src/provider-registry/index.js';
import { initializeSentry } from '../../src/telemetry/sentry.js';
import logger from './logger.js';
import { MCPProvider } from './providers/mcp-provider.js';
import {
	getToolsConfiguration,
	registerTaskMasterTools
} from './tools/index.js';

dotenv.config();

// Initialize Sentry after .env is loaded
initializeSentry();

// Constants
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

/**
 * Main MCP server class that integrates with Task Master
 */
class TaskMasterMCPServer {
	constructor() {
		this.options = {
			name: 'Task Master MCP Server',
			version: packageJson.version
		};

		// Create FastMCP instance
		const fastmcpServer = new FastMCP(this.options);

		// Wrap the underlying MCP server with Sentry instrumentation
		// FastMCP exposes the internal MCP server via _mcpServer property
		if (fastmcpServer._mcpServer && Sentry.wrapMcpServerWithSentry) {
			try {
				fastmcpServer._mcpServer = Sentry.wrapMcpServerWithSentry(
					fastmcpServer._mcpServer
				);
			} catch (error) {
				logger.warn(`Failed to wrap MCP server with Sentry: ${error.message}`);
			}
		}

		this.server = fastmcpServer;
		this.initialized = false;

		this.init = this.init.bind(this);
		this.start = this.start.bind(this);
		this.stop = this.stop.bind(this);

		this.logger = logger;
	}

	/**
	 * Initialize the MCP server with necessary tools and routes
	 */
	async init() {
		if (this.initialized) return;

		const normalizedToolMode = getToolsConfiguration();

		this.logger.info('Task Master MCP Server starting...');
		this.logger.info(`Tool mode configuration: ${normalizedToolMode}`);

		const registrationResult = registerTaskMasterTools(
			this.server,
			normalizedToolMode
		);

		this.logger.info(
			`Normalized tool mode: ${registrationResult.normalizedMode}`
		);
		this.logger.info(
			`Registered ${registrationResult.registeredTools.length} tools successfully`
		);

		if (registrationResult.registeredTools.length > 0) {
			this.logger.debug(
				`Registered tools: ${registrationResult.registeredTools.join(', ')}`
			);
		}

		if (registrationResult.failedTools.length > 0) {
			this.logger.warn(
				`Failed to register ${registrationResult.failedTools.length} tools: ${registrationResult.failedTools.join(', ')}`
			);
		}

		this.initialized = true;

		return this;
	}

	/**
	 * Start the MCP server
	 */
	async start() {
		if (!this.initialized) {
			await this.init();
		}

		// Get transport configuration from environment or defaults
		const transportType = process.env.MCP_TRANSPORT || 'stdio';
		const port = parseInt(process.env.MCP_PORT || '3000', 10);
		const host = process.env.MCP_HOST || '0.0.0.0';
		const endpoint = process.env.MCP_ENDPOINT || '/mcp';
		const basePath = process.env.MCP_BASE_PATH || ''; // Empty string instead of undefined to avoid "/undefined/mcp"
		const stateless = process.env.MCP_STATELESS === 'true';
		const cors = process.env.MCP_CORS !== 'false'; // Default to true
		const sslCert = process.env.MCP_SSL_CERT || undefined;
		const sslKey = process.env.MCP_SSL_KEY || undefined;
		const sslCa = process.env.MCP_SSL_CA || undefined;

		// Configure transport options based on type
		const transportOptions = {
			transportType,
			timeout: 120000 // 2 minutes timeout (in milliseconds)
		};

		if (transportType === 'httpStream') {
			transportOptions.httpStream = {
				port,
				host,
				endpoint: endpoint.startsWith('/') ? endpoint : `/${endpoint}`,
				basePath: basePath || undefined, // Only set if non-empty to avoid "/undefined/mcp"
				stateless,
				cors,
				sslCert,
				sslKey,
				sslCa
			};

			this.logger.info(`Task Master MCP Server starting in HTTP mode on http://${host}:${port}${basePath || ''}${endpoint}`);
		} else {
			this.logger.info('Task Master MCP Server starting in STDIO mode');
		}

		// Start the FastMCP server
		await this.server.start(transportOptions);

		// Register config override handler for HTTP connections
		if (transportType === 'httpStream') {
			this.server.on('connect', (event) => {
				// Apply config overrides from session headers
				this.applyConfigOverrides(event.session);

				// Send connection message
				event.session.server.sendLoggingMessage({
					data: {
						context: event.session.context,
						message: `MCP Server connected: ${event.session.name || 'unknown client'}`
					},
					level: 'info'
				});
				this.registerRemoteProvider(event.session);
			});
		} else {
			// STDIO mode - no config overrides possible
			this.server.on('connect', (event) => {
				event.session.server.sendLoggingMessage({
					data: {
						context: event.session.context,
						message: `MCP Server connected: ${event.session.name || 'unknown client'}`
					},
					level: 'info'
				});
				this.registerRemoteProvider(event.session);
			});
		}

		return this;
	}

	/**
	 * Extract and apply config overrides from session headers
	 * @param {Object} session - The MCP session object
	 */
	applyConfigOverrides(session) {
		// Check if headers are available in session
		// FastMCP provides headers in session.headers or session.request.headers
		const headers = session.headers || session.request?.headers || {};

		// Look for Task Master config override header
		const configHeader = headers['x-taskmaster-config'] || headers['X-TaskMaster-Config'];

		if (configHeader) {
			try {
				// Parse the config override from header
				const configOverrides = JSON.parse(configHeader);

				this.logger.info('Applying config overrides from session headers');

				// Apply overrides to the config manager
				// We need to merge these with the existing config
				// For now, we'll store them in session context for tools to use
				session.taskMasterConfigOverrides = configOverrides;

				// Log the overrides for debugging
				this.logger.debug(`Config overrides: ${JSON.stringify(configOverrides, null, 2)}`);
			} catch (error) {
				this.logger.warn(`Failed to parse config override header: ${error.message}`);
			}
		}
	}

	/**
	 * Register both MCP providers with the provider registry
	 */
	registerRemoteProvider(session) {
		// Check if the server has at least one session
		if (session) {
			// Make sure session has required capabilities
			if (!session.clientCapabilities || !session.clientCapabilities.sampling) {
				// Sampling is only needed for AI provider features (e.g., asking the LLM to generate task expansions).
				// Most MCP clients (Inspector, Cursor, Claude Desktop, etc.) don't advertise sampling.
				// Core tools work fine without it.
				session.server.sendLoggingMessage({
					data: {
						context: session.context,
						message: `AI provider features unavailable — client does not support MCP sampling. Core tools work normally.`
					},
					level: 'info'
				});
				return;
			}

			// Register MCP provider with the Provider Registry

			// Register the unified MCP provider
			const mcpProvider = new MCPProvider();
			mcpProvider.setSession(session);

			// Register provider with the registry
			const providerRegistry = ProviderRegistry.getInstance();
			providerRegistry.registerProvider('mcp', mcpProvider);

			// Note: Connection message already sent in the 'connect' handler above.
			// No need to duplicate it here.
		} else {
			session.server.sendLoggingMessage({
				data: {
					context: session.context,
					message: `No MCP sessions available, providers not registered`
				},
				level: 'warn'
			});
		}
	}

	/**
	 * Stop the MCP server
	 */
	async stop() {
		if (this.server) {
			await this.server.stop();
		}
	}
}

export default TaskMasterMCPServer;
