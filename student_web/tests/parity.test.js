import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { expect, test } from 'vitest';
import { readDesign, readTexts, renderCss } from '../scripts/sync-from-flutter.mjs';
import extra from '../src/l10n/extra.json';

const file = (path) => readFile(resolve(import.meta.dirname, '..', path), 'utf8');

test('colours, sizes and type are the Flutter app\'s own', async () => {
  expect(await file('src/theme/tokens.css')).toBe(renderCss(await readDesign()));
});

test.each(['ar', 'en'])('%s texts are the Flutter app\'s own', async (language) => {
  expect(JSON.parse(await file(`src/l10n/${language}.json`))).toEqual(await readTexts(language));
});

test('web-only texts exist in both languages and hide no Flutter text', async () => {
  expect(Object.keys(extra.ar)).toEqual(Object.keys(extra.en));
  const shared = await readTexts('en');
  expect(Object.keys(extra.en).filter((key) => key in shared)).toEqual([]);
});

test('every text key the code names exists', async () => {
  const { readdir } = await import('node:fs/promises');
  const root = resolve(import.meta.dirname, '../src');
  const known = { ...(await readTexts('en')), ...extra.en };
  const missing = new Set();
  for (const entry of await readdir(root, { recursive: true, withFileTypes: true })) {
    if (!/\.jsx?$/.test(entry.name)) continue;
    const code = await readFile(resolve(entry.parentPath, entry.name), 'utf8');
    for (const [, key] of code.matchAll(/\bt\('(\w+)'/g)) if (!(key in known)) missing.add(key);
  }
  expect([...missing]).toEqual([]);
});
