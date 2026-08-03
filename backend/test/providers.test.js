import test from 'node:test';
import assert from 'node:assert/strict';
import { createAiProvider, GeminiProvider, OpenAIProvider } from '../src/ai/providers.js';

test('Gemini is the default provider and respects its model setting', () => {
  const provider = createAiProvider({ GEMINI_API_KEY: 'test', GEMINI_MODEL: 'gemini-test' });
  assert.ok(provider instanceof GeminiProvider);
  assert.equal(provider.providerName, 'gemini');
  assert.equal(provider.modelName, 'gemini-test');
});

test('OpenAI remains selectable', () => {
  const provider = createAiProvider({ AI_PROVIDER: 'openai', OPENAI_API_KEY: 'test', OPENAI_MODEL: 'openai-test' });
  assert.ok(provider instanceof OpenAIProvider);
  assert.equal(provider.modelName, 'openai-test');
});

test('unknown providers fail at startup', () => {
  assert.throws(() => createAiProvider({ AI_PROVIDER: 'other' }), /Unsupported AI_PROVIDER/);
});
