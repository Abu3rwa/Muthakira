import { useMemo } from 'react';
import ar from '../l10n/ar.json';
import en from '../l10n/en.json';
import extra from '../l10n/extra.json';
import { createFormatters } from './format.js';
import { usePrefs } from './prefs.js';

const TEXTS = { ar: { ...ar, ...extra.ar }, en: { ...en, ...extra.en } };
const plurals = {};

/** Reads `{count, plural, one{…} other{…}}`, the one ICU form the texts use. */
function choosePlural(body, count, language) {
  const forms = {};
  let index = 0;
  while (index < body.length) {
    const open = body.indexOf('{', index);
    if (open < 0) break;
    const name = body.slice(index, open).trim();
    let depth = 1;
    let end = open + 1;
    while (end < body.length && depth > 0) {
      if (body[end] === '{') depth += 1;
      if (body[end] === '}') depth -= 1;
      end += 1;
    }
    forms[name] = body.slice(open + 1, end - 1);
    index = end;
  }
  plurals[language] ??= new Intl.PluralRules(language);
  return forms[plurals[language].select(count)] ?? forms.other ?? '';
}

export function translate(language, key, params = {}, shape = String) {
  let text = TEXTS[language]?.[key];
  if (text === undefined) return key;
  const plural = text.match(/^\{(\w+),\s*plural,([\s\S]*)\}$/);
  if (plural) text = choosePlural(plural[2], Number(params[plural[1]]), language);
  return text.replace(/\{(\w+)\}/g, (whole, name) => {
    const value = params[name];
    if (value === undefined || value === null) return whole;
    return typeof value === 'number' ? shape(String(value)) : String(value);
  });
}

export const hasText = (key) => key in TEXTS.en;

/** Everything a screen needs to write to the student. */
export function useApp() {
  const { locale, digits } = usePrefs();
  return useMemo(() => {
    const fmt = createFormatters({ locale, digits });
    return { locale, fmt, rtl: locale === 'ar', t: (key, params) => translate(locale, key, params, fmt.shape) };
  }, [locale, digits]);
}
