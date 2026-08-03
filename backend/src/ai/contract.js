export const ITEM_TYPES = new Set([
  'event', 'task', 'reminder', 'memory', 'idea', 'list', 'preference',
]);

export const loomSchema = {
  type: 'object', additionalProperties: false, required: ['summary', 'items'],
  properties: {
    summary: { type: 'string' },
    items: { type: 'array', items: {
      type: 'object', additionalProperties: false,
      required: ['type', 'title', 'original_text', 'date', 'time', 'list_name', 'items', 'people', 'confidence', 'needs_confirmation'],
      properties: {
        type: { type: 'string', enum: [...ITEM_TYPES] }, title: { type: 'string' }, original_text: { type: 'string' },
        date: { type: ['string', 'null'], description: 'YYYY-MM-DD or null' },
        time: { type: ['string', 'null'], description: 'HH:MM or null' }, list_name: { type: ['string', 'null'] },
        items: { type: 'array', items: { type: 'string' } }, people: { type: 'array', items: { type: 'string' } },
        confidence: { type: 'number', minimum: 0, maximum: 1 }, needs_confirmation: { type: 'boolean' },
      },
    } },
  },
};

export class InvalidAiResponseError extends Error {
  constructor(message = 'AI returned an invalid or incomplete structured response.') {
    super(message); this.name = 'InvalidAiResponseError'; this.publicMessage = message;
  }
}

const nullableString = (value) => typeof value === 'string' && value.trim() ? value.trim() : null;
const stringList = (value) => Array.isArray(value)
  ? value.filter((item) => typeof item === 'string').map((item) => item.trim()).filter(Boolean) : [];

export function parseAndNormalizeLoomResponse(raw) {
  let value = raw;
  if (typeof raw === 'string') {
    try { value = JSON.parse(raw); } catch { throw new InvalidAiResponseError('AI returned malformed JSON. Please try again.'); }
  }
  if (!value || typeof value !== 'object' || Array.isArray(value) || !Array.isArray(value.items)) throw new InvalidAiResponseError();
  if (typeof value.summary !== 'string') throw new InvalidAiResponseError('AI response is missing a valid summary. Please try again.');
  const items = value.items.map((item, index) => {
    if (!item || typeof item !== 'object' || Array.isArray(item)) throw new InvalidAiResponseError(`AI response item ${index + 1} is invalid. Please try again.`);
    if (typeof item.title !== 'string' || !item.title.trim() || typeof item.original_text !== 'string' || !item.original_text.trim()) {
      throw new InvalidAiResponseError(`AI response item ${index + 1} is incomplete. Please try again.`);
    }
    const numericConfidence = Number(item.confidence);
    return {
      type: ITEM_TYPES.has(item.type) ? item.type : 'memory', title: item.title.trim(), original_text: item.original_text.trim(),
      date: nullableString(item.date), time: nullableString(item.time), list_name: nullableString(item.list_name),
      items: stringList(item.items), people: stringList(item.people),
      confidence: Number.isFinite(numericConfidence) ? Math.min(1, Math.max(0, numericConfidence)) : 0,
      needs_confirmation: typeof item.needs_confirmation === 'boolean' ? item.needs_confirmation : false,
    };
  });
  return { summary: value.summary.trim(), items };
}
