import { toWesternDigits } from '../../core/digits.js';

/** The same rules as the server, so a mistake shows before the request. */
const trimmedLength = (t, value, min, max) => {
  const text = value.trim();
  if (!text) return t('requiredField');
  if (text.length < min) return t('fieldTooShort', { min });
  if (text.length > max) return t('fieldTooLong', { max });
  return null;
};

export const validate = {
  email(t, value) {
    const text = toWesternDigits(value.trim());
    if (!text) return t('requiredField');
    if (text.length > 160) return t('fieldTooLong', { max: 160 });
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(text) ? null : t('errorInvalidEmail');
  },
  password(t, value) {
    if (!value) return t('requiredField');
    if (value.length < 8) return t('fieldPasswordShort');
    return value.length > 128 ? t('fieldTooLong', { max: 128 }) : null;
  },
  name: (t, value) => trimmedLength(t, value, 2, 120),
  classLevel: (t, value) => (value ? null : t('requiredField')),
  resetCode(t, value) {
    const text = value.trim();
    if (!text) return t('requiredField');
    return text.length < 4 || text.length > 12 ? t('errorInvalidResetCode') : null;
  },
  recoveryCode: (t, value) => trimmedLength(t, value, 4, 40),
};

/** Groups a long one-time code so it can be read back. */
export function groupCode(code, size = 5) {
  const raw = code.trim();
  return raw.length <= size ? raw : raw.match(new RegExp(`.{1,${size}}`, 'g')).join('-');
}
