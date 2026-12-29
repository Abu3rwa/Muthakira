import { beforeEach, describe, expect, test, vi } from 'vitest';
import { api, setSessionExpiredHandler, setTransport, tokens } from '../src/core/api.js';
import { parseLooseNumber, toArabicIndicDigits, toWesternDigits } from '../src/core/digits.js';
import { AppFailure, failureKey } from '../src/core/errors.js';
import { createFormatters } from '../src/core/format.js';
import { translate } from '../src/core/l10n.js';
import { validate } from '../src/features/auth/validation.js';

const json = (status, body) => new Response(JSON.stringify(body), { status });

describe('texts and numbers', () => {
  test('Arabic plural forms', () => {
    const days = (count) => translate('ar', 'daysCount', { count }, toArabicIndicDigits);
    expect([1, 2, 5, 30].map(days)).toEqual(['يوم واحد', 'يومان', '٥ أيام', '٣٠ يومًا']);
  });
  test('digits convert both ways', () => {
    expect(toWesternDigits('١٢٣ ۴۵')).toBe('123 45');
    expect(parseLooseNumber(' ١٬٢٥٠٫٥ ')).toBe(12505);
    expect(parseLooseNumber('abc')).toBeNull();
  });
  test('dates are Khartoum time whatever the browser says', () => {
    expect(createFormatters({ locale: 'en', digits: 'western' }).time('2026-12-01T22:30:00Z')).toBe('00:30');
  });
});

describe('form checks match the Flutter app', () => {
  const t = (key) => key;
  test.each([['', 'requiredField'], ['student', 'errorInvalidEmail'], ['student@example', 'errorInvalidEmail'], ['student @example.com', 'errorInvalidEmail'], ['  Student@Example.COM ', null]])(
    'email %j', (value, expected) => expect(validate.email(t, value)).toBe(expected));
  test.each([['123456', null], ['١٢٣٤٥٦', null], ['', 'requiredField'], ['123', 'errorInvalidResetCode'], ['1234567890123', 'errorInvalidResetCode']])(
    'reset code %j', (value, expected) => expect(validate.resetCode(t, value)).toBe(expected));
});

describe('api client', () => {
  let expired;
  beforeEach(() => {
    expired = vi.fn();
    setSessionExpiredHandler(expired);
    tokens.save({ access_token: 'old', refresh_token: 'r1' });
  });

  test('one refresh serves many calls, and each is repeated once', async () => {
    const calls = [];
    setTransport(async (url, { headers }) => {
      calls.push(url);
      if (url.endsWith('/auth/refresh')) return json(200, { tokens: { access_token: 'new', refresh_token: 'r2' } });
      return headers.Authorization === 'Bearer new' ? json(200, { ok: true }) : json(401, { error: { code: 'UNAUTHORIZED' } });
    });
    await Promise.all([api.get('/wallet'), api.get('/exams'), api.get('/packages')]);
    expect(calls.filter((url) => url.endsWith('/auth/refresh'))).toHaveLength(1);
    expect(tokens.refresh()).toBe('r2');
    expect(expired).not.toHaveBeenCalled();
  });

  test('a refused refresh signs out; a dropped connection does not', async () => {
    let answer = () => json(401, { error: { code: 'INVALID_REFRESH_TOKEN' } });
    setTransport(async (url) => (url.endsWith('/auth/refresh') ? answer() : json(401, { error: { code: 'UNAUTHORIZED' } })));
    await expect(api.get('/wallet')).rejects.toMatchObject({ code: 'UNAUTHORIZED' });
    expect(expired).toHaveBeenCalledWith('INVALID_REFRESH_TOKEN');
    expect(tokens.access()).toBeNull();

    expired.mockClear();
    tokens.save({ access_token: 'old', refresh_token: 'r1' });
    answer = () => { throw new TypeError('Failed to fetch'); };
    await expect(api.get('/wallet')).rejects.toMatchObject({ kind: 'network' });
    expect(expired).not.toHaveBeenCalled();
    expect(tokens.refresh()).toBe('r1');
  });

  test('a blocked account ends the session wherever it is reported', async () => {
    setTransport(async () => json(403, { error: { code: 'ACCOUNT_BLOCKED' } }));
    await expect(api.get('/exams')).rejects.toMatchObject({ code: 'ACCOUNT_BLOCKED' });
    expect(expired).toHaveBeenCalledWith('ACCOUNT_BLOCKED');
  });

  test('public calls carry no session', async () => {
    let seen;
    setTransport(async (_, options) => { seen = options.headers; return json(200, {}); });
    await api.get('/public/activities');
    expect(seen.Authorization).toBeUndefined();
  });

  test('server words are never shown; codes map to our texts', () => {
    expect(failureKey(new AppFailure({ kind: 'api', code: 'INSUFFICIENT_CREDITS' }))).toBe('errorInsufficientCredits');
    expect(failureKey(new AppFailure({ kind: 'api', code: 'SOMETHING_NEW' }))).toBe('errorUnknown');
    expect(failureKey(new AppFailure({ kind: 'server', code: 'INTERNAL_ERROR' }))).toBe('errorInternalError');
  });
});

test('counts inside a sentence follow each language', () => {
  expect(translate('en', 'marksWorth', { value: 1 })).toBe('Worth 1 mark');
  expect(translate('en', 'marksWorth', { value: 3 })).toBe('Worth 3 marks');
  expect(translate('ar', 'marksWorth', { value: 2 })).toBe('تساوي درجتان');
});
