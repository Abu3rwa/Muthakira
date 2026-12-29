const ARABIC_INDIC = '٠١٢٣٤٥٦٧٨٩';
const PERSIAN = '۰۱۲۳۴۵۶۷۸۹';

export function toWesternDigits(value) {
  return String(value).replace(/[٠-٩۰-۹]/g, (char) => {
    const arabic = ARABIC_INDIC.indexOf(char);
    return String(arabic >= 0 ? arabic : PERSIAN.indexOf(char));
  });
}

export function toArabicIndicDigits(value) {
  return String(value).replace(/[0-9]/g, (char) => ARABIC_INDIC[Number(char)]);
}

/** Drops spaces and thousands separators, then parses a finite number. */
export function parseLooseNumber(value) {
  const cleaned = toWesternDigits(value).replace(/[\s,٬٫]/g, '');
  if (!cleaned) return null;
  const parsed = Number(cleaned);
  return Number.isFinite(parsed) ? parsed : null;
}

export const containsArabic = (value) => /[؀-ۿ]/.test(value);
