// Preload script: suppress DEP0205 from @sentry/node v10 using deprecated module.register().
// This file is loaded via `node --import` so it executes BEFORE any ESM imports are hoisted.
// Will be removed when Sentry upgrades to module.registerHooks().

// Suppress DEP0205: @sentry/node v10 uses deprecated module.register()
const originalEmitWarning = process.emitWarning;
process.emitWarning = function (warning, type, code, ...args) {
	if (code === 'DEP0205') return;
	return originalEmitWarning.call(this, warning, type, code, ...args);
};

// Suppress FastMCP client capabilities warning (cosmetic stdio transport race condition)
// This warning appears because FastMCP polls for capabilities before the client sends initialize.
// The connection works fine despite the warning.
const originalConsoleWarn = console.warn;
console.warn = function (...args) {
	if (args.length > 0 && typeof args[0] === 'string' && args[0].includes('could not infer client capabilities')) {
		return;
	}
	return originalConsoleWarn.apply(console, args);
};
