#!/usr/bin/env node

// Wrapper for the MCP server that injects DEP0205 suppression before the bundled code loads.
// This is needed because @sentry/node v10 uses deprecated module.register() and ESM imports
// are hoisted, so inline suppression in the bundle runs too late.

// Suppress DEP0205: @sentry/node v10 uses deprecated module.register().
const originalEmitWarning = process.emitWarning;
process.emitWarning = function (warning, type, code, ...args) {
	if (code === 'DEP0205') return;
	return originalEmitWarning.call(this, warning, type, code, ...args);
};

// Suppress FastMCP client capabilities warning (cosmetic stdio transport race condition)
const originalConsoleWarn = console.warn;
console.warn = function (...args) {
	if (args.length > 0 && typeof args[0] === 'string' && args[0].includes('could not infer client capabilities')) {
		return;
	}
	return originalConsoleWarn.apply(console, args);
};

// Now load the actual bundled MCP server.
import('../dist/mcp-server.js');
