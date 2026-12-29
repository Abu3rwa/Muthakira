import { useMemo } from 'react';
import ar from '../l10n/ar.json';
import en from '../l10n/en.json';
import extra from '../l10n/extra.json';
import { createFormatters } from './format.js';
import { usePrefs } from './prefs.js';

const TEXTS = { ar: { ...ar, ...extra.ar }, en: { ...en, ...extra.en } };
const plurals = {};

/** The place just after the brace that closes the one opened before `from`. */
function closing(text, from) {
  let depth = 1;
  let end = from;
  while (end < text.length && depth > 0) {
    if (text[end] === '{') depth += 1;
    if (text[end] === '}') depth -= 1;
    end += 1;
  }
  return end;
}

/** Reads `one{…} =2{…} other{…}` and picks the form for this count. */
function choosePlural(body, count, language) {
  const forms = {};
  let index = 0;
  while (index < body.length) {
    const open = body.indexOf('{', index);
    if (open < 0) break;
    const end = closing(body, open + 1);
    forms[body.slice(index, open).trim()] = body.slice(open + 1, end - 1);
    index = end;
  }
  plurals[language] ??= new Intl.PluralRules(language);
  return forms[`=${count}`] ?? forms[plurals[language].select(count)] ?? forms.other ?? '';
}

/** Fills `{name}` and `{name, plural, …}`, the two ICU forms the texts use. */
function fill(text, language, params, shape) {
  let out = '';
  let index = 0;
  while (index < text.length) {
    const open = text.indexOf('{', index);
    if (open < 0) return out + text.slice(index);
    const end = closing(text, open + 1);
    const body = text.slice(open + 1, end - 1);
    const [name] = body.split(',', 1);
    const value = params[name.trim()];
    const plural = body.match(/^\s*\w+\s*,\s*plural\s*,([\s\S]*)$/);
    out += text.slice(index, open);
    if (plural) out += fill(choosePlural(plural[1], Number(value), language), language, params, shape);
    else if (value === undefined || value === null) out += text.slice(open, end);
    else out += typeof value === 'number' ? shape(String(value)) : String(value);
    index = end;
  }
  return out;
}

export function translate(language, key, params = {}, shape = String) {
  const text = TEXTS[language]?.[key];
  return text === undefined ? key : fill(text, language, params, shape);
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
