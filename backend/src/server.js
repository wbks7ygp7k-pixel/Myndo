import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
loadEnv(path.join(__dirname, '..', '.env'));

const PORT = Number(process.env.PORT || 8787);
const MODEL = process.env.OPENAI_MODEL || 'gpt-5-mini';
const ALLOWED_ORIGIN = process.env.ALLOWED_ORIGIN || '*';

const schema = {
  type: 'object',
  additionalProperties: false,
  required: ['items', 'summary'],
  properties: {
    summary: { type: 'string' },
    items: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['type','title','original_text','date','time','list_name','items','people','confidence','needs_confirmation'],
        properties: {
          type: { type: 'string', enum: ['event','task','reminder','memory','idea','list','preference'] },
          title: { type: 'string' },
          original_text: { type: 'string' },
          date: { type: ['string','null'], description: 'YYYY-MM-DD or null' },
          time: { type: ['string','null'], description: 'HH:MM or null' },
          list_name: { type: ['string','null'] },
          items: { type: 'array', items: { type: 'string' } },
          people: { type: 'array', items: { type: 'string' } },
          confidence: { type: 'number', minimum: 0, maximum: 1 },
          needs_confirmation: { type: 'boolean' }
        }
      }
    }
  }
};

const systemPrompt = `You are LOOM, the intent extraction engine for Myndo, a Slovenian life-assistance app.
Convert the user's Slovenian or English thought into one or more structured items.
Rules:
- Today is supplied explicitly in the user input. Resolve relative dates using Europe/Ljubljana.
- Split multiple intentions into separate items.
- Do not invent a date, time, person, or list name.
- Shopping products belong to type list. Use list_name "Nakupovalni seznam" unless a more specific shop/category is explicit.
- "Zapomni si" and stable facts are memory or preference.
- Use needs_confirmation when a required meaning is genuinely ambiguous.
- Keep titles short and natural in Slovenian.
- Return only schema-conforming structured output.`;

function loadEnv(file) {
  if (!fs.existsSync(file)) return;
  for (const raw of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith('#')) continue;
    const i = line.indexOf('=');
    if (i < 1) continue;
    const key = line.slice(0, i).trim();
    const value = line.slice(i + 1).trim().replace(/^['"]|['"]$/g, '');
    if (!(key in process.env)) process.env[key] = value;
  }
}

function json(res, status, body) {
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'access-control-allow-origin': ALLOWED_ORIGIN,
    'access-control-allow-headers': 'content-type',
    'access-control-allow-methods': 'GET,POST,OPTIONS',
  });
  res.end(JSON.stringify(body));
}

async function readJson(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 64_000) throw new Error('Request too large');
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
}

function extractOutputText(data) {
  if (typeof data.output_text === 'string') return data.output_text;
  for (const item of data.output || []) {
    for (const content of item.content || []) {
      if (content.type === 'output_text' && typeof content.text === 'string') return content.text;
    }
  }
  throw new Error('OpenAI response did not contain output text');
}

async function analyzeThought(text, timezone = 'Europe/Ljubljana') {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) throw new Error('OPENAI_API_KEY is not configured');
  const now = new Intl.DateTimeFormat('en-CA', {
    timeZone: timezone, year: 'numeric', month: '2-digit', day: '2-digit'
  }).format(new Date());

  const response = await fetch('https://api.openai.com/v1/responses', {
    method: 'POST',
    headers: { 'authorization': `Bearer ${apiKey}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      model: MODEL,
      instructions: systemPrompt,
      input: `Current date: ${now}\nTimezone: ${timezone}\nUser thought: ${text}`,
      text: {
        format: {
          type: 'json_schema',
          name: 'myndo_analysis',
          strict: true,
          schema
        }
      }
    })
  });

  const data = await response.json();
  if (!response.ok) throw new Error(data?.error?.message || `OpenAI request failed (${response.status})`);
  return JSON.parse(extractOutputText(data));
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') return json(res, 204, {});
  if (req.method === 'GET' && req.url === '/health') {
    return json(res, 200, { ok: true, service: 'myndo-backend', aiConfigured: Boolean(process.env.OPENAI_API_KEY), model: MODEL });
  }
  if (req.method === 'POST' && req.url === '/api/loom/analyze') {
    try {
      const body = await readJson(req);
      const text = String(body.text || '').trim();
      if (!text) return json(res, 400, { error: 'Text is required.' });
      if (text.length > 4000) return json(res, 400, { error: 'Text is too long.' });
      const result = await analyzeThought(text, body.timezone || 'Europe/Ljubljana');
      return json(res, 200, result);
    } catch (error) {
      console.error(error);
      return json(res, 500, { error: error.message || 'Unexpected server error.' });
    }
  }
  return json(res, 404, { error: 'Not found.' });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`Myndo backend: http://127.0.0.1:${PORT}`);
  console.log(`AI model: ${MODEL}`);
});
