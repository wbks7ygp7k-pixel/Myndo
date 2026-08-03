import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createAiProvider } from './ai/providers.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
loadEnv(path.join(__dirname, '..', '.env'));

const PORT = Number(process.env.PORT || 8787);
const ALLOWED_ORIGIN = process.env.ALLOWED_ORIGIN || '*';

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
  try {
    return JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
  } catch {
    const error = new Error('Request body must be valid JSON.');
    error.statusCode = 400;
    error.publicMessage = error.message;
    throw error;
  }
}

export function createServer({ env = process.env, provider = createAiProvider(env) } = {}) {
  return http.createServer(async (req, res) => {
    console.log(`[request] ${req.method} ${req.url}`);
    if (req.method === 'OPTIONS') return json(res, 204, {});
    if (req.method === 'GET' && req.url === '/health') {
      const keyConfigured = provider.providerName === 'gemini' ? Boolean(env.GEMINI_API_KEY) : Boolean(env.OPENAI_API_KEY);
      return json(res, 200, { ok: true, service: 'myndo-backend', aiConfigured: keyConfigured, provider: provider.providerName, model: provider.modelName });
    }
    if (req.method === 'POST' && req.url === '/api/loom/analyze') {
      try {
        const body = await readJson(req);
        const text = String(body.text || '').trim();
        if (!text) return json(res, 400, { error: 'Text is required.' });
        if (text.length > 4000) return json(res, 400, { error: 'Text is too long.' });
        const result = await provider.analyzeLoom(text, body.timezone || 'Europe/Ljubljana');
        return json(res, 200, result);
      } catch (error) {
        const status = error.statusCode || (error.name === 'InvalidAiResponseError' || error.name === 'AiProviderError' ? 502 : 500);
        console.error(`[loom] ${error.name || 'Error'} provider=${provider.providerName} status=${error.status || status}`);
        return json(res, status, { error: error.publicMessage || 'Unexpected server error.' });
      }
    }
    return json(res, 404, { error: 'Not found.' });
  });
}

export function startServer({ env = process.env } = {}) {
  const provider = createAiProvider(env);
  const server = createServer({ env, provider });
  server.listen(PORT, '127.0.0.1', () => {
    console.log(`Myndo backend: http://127.0.0.1:${PORT}`);
    console.log(`AI provider: ${provider.providerName}`);
    console.log(`AI model: ${provider.modelName}`);
  });
  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) startServer();
