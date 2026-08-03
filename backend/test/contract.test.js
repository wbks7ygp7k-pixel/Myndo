import test from 'node:test';
import assert from 'node:assert/strict';
import { InvalidAiResponseError, parseAndNormalizeLoomResponse } from '../src/ai/contract.js';

test('normalizes unknown types, missing lists and confidence bounds', () => {
  const result = parseAndNormalizeLoomResponse({ summary: 'Test', items: [{
    type: 'unknown', title: ' Naslov ', original_text: ' Besedilo ', confidence: 4,
  }] });
  assert.deepEqual(result, { summary: 'Test', items: [{
    type: 'memory', title: 'Naslov', original_text: 'Besedilo', date: null, time: null,
    list_name: null, items: [], people: [], confidence: 1, needs_confirmation: false,
  }] });
});

test('clamps negative confidence', () => {
  const result = parseAndNormalizeLoomResponse({ summary: '', items: [{ type: 'task', title: 'T', original_text: 'O', confidence: -1 }] });
  assert.equal(result.items[0].confidence, 0);
});

test('rejects malformed and incomplete responses with safe messages', () => {
  assert.throws(() => parseAndNormalizeLoomResponse('{nope'), InvalidAiResponseError);
  assert.throws(() => parseAndNormalizeLoomResponse({ summary: 'x', items: [{}] }), /incomplete/);
});
