import { createStore, useStore } from './store.js';
import { storage } from './storage.js';

export const MIN_TEXT_SCALE = 0.85;
export const MAX_TEXT_SCALE = 1.5;

const KEYS = {
  locale: 'settings.locale',
  theme: 'settings.theme',
  textScale: 'settings.text_scale',
  digits: 'settings.digits',
  sound: 'settings.sound',
};
/** Things shown once on this device, such as the introduction. */
export const seen = (name) => storage.get(`seen.${name}`) === '1';
export const markSeen = (name) => storage.set(`seen.${name}`, '1');
const LAST_ATTEMPTS = 'practice.last_attempts';

const clampScale = (value) => {
  const number = Number(value);
  return Number.isFinite(number) && number > 0 ? Math.min(MAX_TEXT_SCALE, Math.max(MIN_TEXT_SCALE, number)) : 1;
};

function load() {
  const theme = storage.get(KEYS.theme);
  return {
    locale: storage.get(KEYS.locale) === 'en' ? 'en' : 'ar',
    theme: theme === 'light' || theme === 'dark' ? theme : 'system',
    textScale: clampScale(storage.get(KEYS.textScale) ?? 1),
    digits: storage.get(KEYS.digits) === 'western' ? 'western' : 'arabic',
    sound: storage.get(KEYS.sound) !== 'false',
  };
}

export const prefs = createStore(load());
export const usePrefs = () => useStore(prefs);

export function setPref(name, value) {
  const next = name === 'textScale' ? clampScale(value) : value;
  storage.set(KEYS[name], String(next));
  prefs.set({ [name]: next });
}

export const reloadPrefs = () => prefs.set(load());

export const lastAttemptFor = (examId) => storage.getJson(LAST_ATTEMPTS, {})[examId] ?? null;
export function setLastAttempt(examId, attemptId) {
  storage.setJson(LAST_ATTEMPTS, { ...storage.getJson(LAST_ATTEMPTS, {}), [examId]: attemptId });
}
export const clearUserPrefs = () => storage.remove(LAST_ATTEMPTS);

const systemDark = () => window.matchMedia?.('(prefers-color-scheme: dark)');

/** Puts language, direction, theme and text size on the page itself. */
export function applyPrefs() {
  const { locale, theme, textScale } = prefs.get();
  const root = document.documentElement;
  const dark = theme === 'dark' || (theme === 'system' && Boolean(systemDark()?.matches));
  root.lang = locale;
  root.dir = locale === 'ar' ? 'rtl' : 'ltr';
  root.dataset.theme = dark ? 'dark' : 'light';
  root.style.setProperty('--text-scale', String(textScale));
  root.classList.toggle('big-text', textScale > 1.3);
  root.style.setProperty('--tracking', locale === 'ar' ? '0' : '1');
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', dark ? '#1e1720' : '#fbf5f2');
}

export function watchPrefs() {
  applyPrefs();
  const media = systemDark();
  media?.addEventListener?.('change', applyPrefs);
  const stop = prefs.subscribe(applyPrefs);
  return () => { stop(); media?.removeEventListener?.('change', applyPrefs); };
}
