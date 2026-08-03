import { loomSchema, parseAndNormalizeLoomResponse } from './contract.js';

export const DEFAULT_GEMINI_MODEL = 'gemini-3.6-flash';
export const DEFAULT_OPENAI_MODEL = 'gpt-5-mini';
const systemPrompt = `You are LOOM, the intent extraction engine for Myndo, a Slovenian life-assistance app.
Convert the user's Slovenian or English thought into one or more structured items.
Rules:
- Today is supplied explicitly in the user input. Resolve relative dates using the supplied timezone.
- Split multiple intentions into separate items.
- Do not invent a date, time, person, or list name.
- Shopping products belong to type list. Use list_name "Nakupovalni seznam" unless a more specific shop/category is explicit.
- "Zapomni si" and stable facts are memory or preference.
- Use needs_confirmation when a required meaning is genuinely ambiguous.
- Keep titles short and natural in Slovenian.
- Return only schema-conforming structured output.`;

export class AiProviderError extends Error {
  constructor(providerName, status) {
    super(`${providerName} request failed${status ? ` (${status})` : ''}`);
    this.name = 'AiProviderError'; this.providerName = providerName; this.status = status;
    this.publicMessage = 'AI analysis is temporarily unavailable. Please try again.';
  }
}

function currentDate(timezone) {
  try { return new Intl.DateTimeFormat('en-CA', { timeZone: timezone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date()); }
  catch { return new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Ljubljana', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date()); }
}
const userPrompt = (text, timezone) => `Current date: ${currentDate(timezone)}\nTimezone: ${timezone}\nUser thought: ${text}`;

export class GeminiProvider {
  constructor({ apiKey, model = DEFAULT_GEMINI_MODEL, fetchImpl = fetch } = {}) {
    this.providerName = 'gemini'; this.modelName = model; this.apiKey = apiKey; this.fetchImpl = fetchImpl;
  }
  async analyzeLoom(text, timezone) {
    if (!this.apiKey) throw new AiProviderError(this.providerName);
    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(this.modelName)}:generateContent`;
    let response;
    try {
      response = await this.fetchImpl(endpoint, { method: 'POST', headers: { 'x-goog-api-key': this.apiKey, 'content-type': 'application/json' },
        body: JSON.stringify({ systemInstruction: { parts: [{ text: systemPrompt }] }, contents: [{ role: 'user', parts: [{ text: userPrompt(text, timezone) }] }],
          generationConfig: { responseMimeType: 'application/json', responseJsonSchema: loomSchema } }) });
    } catch { throw new AiProviderError(this.providerName); }
    if (!response.ok) throw new AiProviderError(this.providerName, response.status);
    let data;
    try { data = await response.json(); } catch { throw new AiProviderError(this.providerName, response.status); }
    const output = data?.candidates?.[0]?.content?.parts?.map((part) => part?.text || '').join('');
    return parseAndNormalizeLoomResponse(output);
  }
}

function extractOpenAiText(data) {
  if (typeof data.output_text === 'string') return data.output_text;
  for (const item of data.output || []) for (const content of item.content || []) {
    if (content.type === 'output_text' && typeof content.text === 'string') return content.text;
  }
  return null;
}

export class OpenAIProvider {
  constructor({ apiKey, model = DEFAULT_OPENAI_MODEL, fetchImpl = fetch } = {}) {
    this.providerName = 'openai'; this.modelName = model; this.apiKey = apiKey; this.fetchImpl = fetchImpl;
  }
  async analyzeLoom(text, timezone) {
    if (!this.apiKey) throw new AiProviderError(this.providerName);
    let response;
    try {
      response = await this.fetchImpl('https://api.openai.com/v1/responses', { method: 'POST', headers: { authorization: `Bearer ${this.apiKey}`, 'content-type': 'application/json' },
        body: JSON.stringify({ model: this.modelName, instructions: systemPrompt, input: userPrompt(text, timezone),
          text: { format: { type: 'json_schema', name: 'myndo_analysis', strict: true, schema: loomSchema } } }) });
    } catch { throw new AiProviderError(this.providerName); }
    if (!response.ok) throw new AiProviderError(this.providerName, response.status);
    let data;
    try { data = await response.json(); } catch { throw new AiProviderError(this.providerName, response.status); }
    return parseAndNormalizeLoomResponse(extractOpenAiText(data));
  }
}

export function createAiProvider(env = process.env, options = {}) {
  const provider = String(env.AI_PROVIDER || 'gemini').trim().toLowerCase();
  if (provider === 'gemini') return new GeminiProvider({ apiKey: env.GEMINI_API_KEY, model: env.GEMINI_MODEL || DEFAULT_GEMINI_MODEL, ...options });
  if (provider === 'openai') return new OpenAIProvider({ apiKey: env.OPENAI_API_KEY, model: env.OPENAI_MODEL || DEFAULT_OPENAI_MODEL, ...options });
  throw new Error(`Unsupported AI_PROVIDER: ${provider}`);
}
