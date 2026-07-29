const { GeminiCliProvider } = await import(
	'../../../src/ai-providers/gemini-cli.js'
);

describe('GeminiCliProvider optional dependency handling', () => {
	it('should fail gracefully when the optional SDK is unavailable', async () => {
		const provider = new GeminiCliProvider();

		await expect(provider.getClient({})).rejects.toThrow(
			/Gemini CLI provider package is not installed/i
		);
	});
});
