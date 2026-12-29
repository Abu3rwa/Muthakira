import { api, setSessionExpiredHandler, tokens } from '../../core/api.js';
import { toWesternDigits } from '../../core/digits.js';
import { AppFailure, toFailure } from '../../core/errors.js';
import { forget } from '../../core/kept.js';
import { clearUserPrefs } from '../../core/prefs.js';
import { storage } from '../../core/storage.js';
import { createStore, useStore } from '../../core/store.js';
import { loadWallet, resetWallet } from '../wallet/wallet.js';

/** Startup never waits on a sleeping server longer than this. */
export const RESTORE_TIMEOUT = 12_000;

const empty = { status: 'unknown', user: null, profile: null, recoveryCode: null };
export const session = createStore(empty);
export const useSession = () => useStore(session);

/** Who used the app last, so it opens at once while the server is asked. */
const LAST = 'auth.last_session';

const normaliseEmail = (raw) => toWesternDigits(raw.trim()).toLowerCase();

function adopt({ user, profile }) {
  const blocked = user?.status === 'blocked';
  session.set({ status: blocked ? 'blocked' : 'signedIn', user, profile: profile ?? session.get().profile });
  if (blocked) return;
  storage.setJson(LAST, { user, profile: session.get().profile });
  void loadWallet(user.id);
}

function leave(status) {
  tokens.clear();
  storage.remove(LAST);
  clearUserPrefs();
  forget();
  resetWallet(session.get().user?.id);
  session.set({ ...empty, status });
}

setSessionExpiredHandler((code) => leave(code === 'ACCOUNT_BLOCKED' ? 'blocked' : 'signedOut'));

export async function restoreSession() {
  if (!tokens.access()) {
    session.set({ status: 'signedOut' });
    return;
  }
  const last = storage.getJson(LAST, null);
  if (last?.user?.id) {
    adopt(last);
    void refreshProfile();
    return;
  }
  try {
    adopt(await api.get('/auth/me', { timeout: RESTORE_TIMEOUT }));
  } catch (error) {
    const failure = toFailure(error);
    if (failure.isBlocked) leave('blocked');
    // The server may still be waking: keep the tokens for the next visit.
    else if (failure.isOffline || failure.kind === 'server') session.set({ status: 'signedOut' });
    else leave('signedOut');
  }
}

export async function signIn({ email, password }) {
  const body = await api.post('/auth/login', { email: normaliseEmail(email), password });
  if (body.user?.kind && body.user.kind !== 'student') throw new AppFailure({ kind: 'api', code: 'STUDENT_ONLY', status: 403 });
  tokens.save(body.tokens);
  adopt(body);
  await refreshProfile();
}

export async function signUp({ email, password, name, classLevel, stream, language }) {
  const body = await api.post('/auth/student/signup', {
    email: normaliseEmail(email), password, name: name.trim(), classLevel: classLevel.trim(),
    stream: stream?.trim() || null, language,
  });
  tokens.save(body.tokens);
  session.set({ recoveryCode: body.recovery_code ?? null });
  adopt({ user: body.user, profile: body.profile ?? { class_level: classLevel, stream: stream || null, language } });
}

/** The session is already valid, so a failed profile read never signs out. */
export async function refreshProfile() {
  try { adopt(await api.get('/auth/me')); } catch { /* keep what is shown */ }
}

export const requestResetCode = async (email) =>
  (await api.post('/auth/password/forgot', { email: normaliseEmail(email) })).expires_in ?? 0;

export const resetWithCode = ({ email, code, newPassword }) =>
  api.post('/auth/password/reset', { email: normaliseEmail(email), code: toWesternDigits(code.trim()), newPassword });

export const resetWithRecoveryCode = async ({ email, recoveryCode, newPassword }) =>
  (await api.post('/auth/recovery/reset', {
    email: normaliseEmail(email), recoveryCode: recoveryCode.trim().toUpperCase(), newPassword,
  })).recovery_code;

export const clearRecoveryCode = () => session.set({ recoveryCode: null });
export const signOut = () => leave('signedOut');

