/**
 * Figure tokens are the only way authored text points at a drawing:
 * `[[fig:key]]`. The server stores the key and ships the sanitised figure with
 * the content; the dashboard resolves keys for previews and never stores
 * markup of its own.
 */
export const FIGURE_TOKEN = /\[\[\s*fig\s*:\s*([^\]]*?)\s*\]\]/gi;

export function figureTokensIn(text) {
  const found = [];
  const source = String(text ?? '');
  FIGURE_TOKEN.lastIndex = 0;
  let match;
  while ((match = FIGURE_TOKEN.exec(source))) {
    found.push({ raw: match[0], key: match[1], index: match.index });
  }
  return found;
}

export function figureKeysInText(text) {
  return [...new Set(figureTokensIn(text).map((token) => token.key))];
}

/** Splits one plain string into text and figure segments, in reading order. */
export function splitFigureTokens(text) {
  const source = String(text ?? '');
  const parts = [];
  let cursor = 0;
  for (const token of figureTokensIn(source)) {
    if (token.index > cursor) parts.push({ text: source.slice(cursor, token.index) });
    parts.push({ key: token.key, raw: token.raw });
    cursor = token.index + token.raw.length;
  }
  if (cursor < source.length) parts.push({ text: source.slice(cursor) });
  return parts;
}

export function hasFigureToken(text) {
  FIGURE_TOKEN.lastIndex = 0;
  return FIGURE_TOKEN.test(String(text ?? ''));
}

/** Every figure key inside a stored content value (blocks, parts, faces). */
export function collectFigureKeys(value) {
  const keys = new Set();
  const visit = (node) => {
    if (typeof node === 'string') {
      for (const key of figureKeysInText(node)) keys.add(key);
      return;
    }
    if (Array.isArray(node)) {
      for (const item of node) visit(item);
      return;
    }
    if (!node || typeof node !== 'object') return;
    if (node.type === 'figure' && typeof node.data?.figure_key === 'string') {
      keys.add(node.data.figure_key.trim());
    }
    for (const child of Object.values(node)) visit(child);
  };
  visit(value);
  keys.delete('');
  return [...keys];
}
