/** Latin runs inside Arabic sentences must keep their own order. */
export const isolateLtr = (value) => (value ? `\u2066${value}\u2069` : value);
export const isolateRtl = (value) => (value ? `\u2067${value}\u2069` : value);

const ARABIC_LETTERS = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح', 'ط', 'ي'];
const ENGLISH_LETTERS = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];

export const directionOfLanguage = (language) => (language === 'en' ? 'ltr' : 'rtl');

/** Option letters exactly as the server marks them. */
export const optionLettersFor = (language) => (language === 'en' ? ENGLISH_LETTERS : ARABIC_LETTERS);
export const optionLetterAt = (language, index) => optionLettersFor(language)[index] ?? '';

/** Direction of the first strong character, the same rule as `dir="auto"`. */
export function contentDirection(text) {
  for (const char of String(text ?? '')) {
    if (/[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]/.test(char)) return 'rtl';
    if (/[A-Za-z]/.test(char)) return 'ltr';
  }
  return 'ltr';
}
