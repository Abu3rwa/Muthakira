import { hasText } from './l10n.js';

/** Every failure the screens see. The server's English message is never shown. */
export class AppFailure extends Error {
  constructor({ kind, code = 'UNKNOWN_ERROR', status = null, fields = {}, details = null, requestId = null }) {
    super(code);
    this.name = 'AppFailure';
    Object.assign(this, { kind, code, status, fields, details, requestId });
  }

  get isOffline() { return this.kind === 'network' || this.kind === 'timeout'; }
  get isTimeout() { return this.kind === 'timeout'; }
  get isBlocked() { return this.code === 'ACCOUNT_BLOCKED'; }
}

export const toFailure = (error) =>
  (error instanceof AppFailure ? error : new AppFailure({ kind: 'unknown' }));

const STATUS_CODES = {
  401: 'UNAUTHORIZED', 402: 'INSUFFICIENT_CREDITS', 403: 'FORBIDDEN', 404: 'NOT_FOUND', 409: 'DUPLICATE_VALUE',
  413: 'RECEIPT_TOO_LARGE', 422: 'VALIDATION_ERROR', 429: 'RATE_LIMITED',
};

export function failureFromResponse(status, body) {
  const envelope = body && typeof body.error === 'object' && body.error !== null ? body.error : {};
  const requestId = envelope.request_id ?? null;
  if (status >= 500 && !envelope.code) return new AppFailure({ kind: 'server', code: 'INTERNAL_ERROR', status, requestId });
  const fields = {};
  if (Array.isArray(envelope.details)) {
    for (const item of envelope.details) if (item?.path && item?.message) fields[String(item.path)] = String(item.message);
  }
  return new AppFailure({
    kind: status >= 500 ? 'server' : 'api',
    code: envelope.code ?? STATUS_CODES[status] ?? 'UNKNOWN_ERROR',
    status, fields, details: envelope.details ?? null, requestId,
  });
}

/** Codes whose text key is not simply the code in camel case. */
const ALIASES = {
  MAIL_VERIFY_FAILED: 'errorMailSendFailed',
  ANSWER_NOT_FOUND: 'errorNotFound',
  AI_NOT_CONFIGURED: 'errorAiDisabled',
  AI_UPSTREAM_ERROR: 'errorAiUpstream',
  JOB_NOT_FOUND: 'errorGenerationNotFound',
  ROLE_FORBIDDEN: 'errorForbidden',
  UNKNOWN_ERROR: 'errorUnknown',
};

export function failureKey(failure) {
  if (failure.kind === 'network') return 'errorNetworkError';
  // Paid AI steps answer 502/503 with a code the student can act on.
  const camel = failure.code.toLowerCase().replace(/(?:^|_)([a-z0-9])/g, (_, char) => char.toUpperCase());
  const key = ALIASES[failure.code] ?? `error${camel}`;
  if (hasText(key)) return key;
  return failure.kind === 'server' ? 'errorInternalError' : 'errorUnknown';
}

export const failureMessage = (t, failure) => t(failureKey(failure));
