import { jest } from '@jest/globals';

const mockGenerateText = jest.fn();
const mockGenerateObject = jest.fn();

jest.unstable_mockModule('ai', () => ({
	generateText: mockGenerateText,
	streamText: jest.fn(),
	generateObject: mockGenerateObject,
	streamObject: jest.fn(),
	zodSchema: jest.fn((schema) => schema),
	NoObjectGeneratedError: class NoObjectGeneratedError extends Error {},
	JSONParseError: class JSONParseError extends Error {},
	jsonSchema: jest.fn((schema) => schema)
}));

jest.unstable_mockModule('../../../scripts/modules/utils.js', () => ({
	log: jest.fn(),
	findProjectRoot: jest.fn(() => '/mock/project/root'),
	isEmpty: jest.fn(
		(val) =>
			!val ||
			(Array.isArray(val) && val.length === 0) ||
			(typeof val === 'object' && Object.keys(val).length === 0)
	),
	resolveEnvVariable: jest.fn((key) => process.env[key])
}));

jest.unstable_mockModule('../../../src/telemetry/sentry.js', () => ({
	getAITelemetryConfig: jest.fn(() => undefined),
	hashProjectRoot: jest.fn(() => 'mock-hash')
}));

const { OllamaAIProvider } = await import('../../../src/ai-providers/ollama.js');

describe('OllamaAIProvider', () => {
	beforeEach(() => {
		jest.clearAllMocks();
	});

	it('should convert system messages into instructions for Ollama requests', async () => {
		mockGenerateText.mockResolvedValue({
			text: 'ok',
			usage: { inputTokens: 1, outputTokens: 1, totalTokens: 2 }
		});

		const provider = new OllamaAIProvider();
		await provider.generateText({
			modelId: 'llama3.2:latest',
			messages: [
				{ role: 'system', content: 'Be concise' },
				{ role: 'user', content: 'Hello' }
			]
		});

		expect(mockGenerateText).toHaveBeenCalledWith(
			expect.objectContaining({
				instructions: 'Be concise',
				messages: [{ role: 'user', content: 'Hello' }]
			})
		);
	});
});
