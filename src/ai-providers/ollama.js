/**
 * ollama.js
 * AI provider implementation for Ollama models using the ollama-ai-provider-v2 package.
 */

import { createOllama } from 'ollama-ai-provider-v2';
import { BaseAIProvider } from './base-provider.js';

export class OllamaAIProvider extends BaseAIProvider {
	constructor() {
		super();
		this.name = 'Ollama';
	}

	/**
	 * Override auth validation - Ollama doesn't require API keys
	 * @param {object} params - Parameters to validate
	 */
	validateAuth(_params) {
		// Ollama runs locally and doesn't require API keys
		// No authentication validation needed
	}

	/**
	 * Ollama expects system prompts as an `instructions` field rather than role-based
	 * system messages. Convert them before sending the request.
	 */
	prepareRequestPayload(params) {
		const messages = Array.isArray(params.messages) ? params.messages : [];
		const systemMessages = messages.filter((message) => message.role === 'system');
		const nonSystemMessages = messages.filter((message) => message.role !== 'system');
		const instructions = systemMessages
			.map((message) => this.stringifyContent(message.content))
			.filter(Boolean)
			.join('\n\n');

		return {
			messages: nonSystemMessages,
			instructions: instructions || params.instructions
		};
	}

	stringifyContent(content) {
		if (typeof content === 'string') {
			return content;
		}
		if (Array.isArray(content)) {
			return content.map((part) => this.stringifyContent(part)).join('\n');
		}
		if (content && typeof content === 'object') {
			return JSON.stringify(content);
		}
		return '';
	}

	/**
	 * Creates and returns an Ollama client instance.
	 * @param {object} params - Parameters for client initialization
	 * @param {string} [params.baseURL] - Optional Ollama base URL (defaults to http://localhost:11434)
	 * @returns {Function} Ollama client function
	 * @throws {Error} If initialization fails
	 */
	getClient(params) {
		try {
			const { baseURL } = params;

			return createOllama({
				...(baseURL && { baseURL })
			});
		} catch (error) {
			this.handleError('client initialization', error);
		}
	}

	isRequiredApiKey() {
		return false;
	}

	/**
	 * Returns the required API key environment variable name for Ollama.
	 * @returns {string} The environment variable name
	 */
	getRequiredApiKeyName() {
		return 'OLLAMA_API_KEY';
	}
}
