import { useState } from 'react';
import { Link, Navigate, useLocation, useNavigate } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { seen, setPref } from '../../core/prefs.js';
import { AppMark, AuthPage, Button, Checkbox, CopyField, Dialog, Icon, Notice, PasswordField, Segmented, SelectField, TextField, snack, usePageTitle } from '../../ui/index.jsx';
import { clearRecoveryCode, requestResetCode, resetWithCode, resetWithRecoveryCode, signIn, signUp, useSession } from './session.js';
import { groupCode, validate } from './validation.js';

/** Runs one form action at a time and keeps its failure beside the form. */
function useAction() {
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState(null);
  async function run(action) {
    if (busy) return false;
    setBusy(true);
    setFailure(null);
    try {
      await action();
      return true;
    } catch (error) {
      setFailure(toFailure(error));
      return false;
    } finally {
      setBusy(false);
    }
  }
  return { busy, failure, run };
}

const FormError = ({ failure }) => {
  const { t } = useApp();
  return failure ? <p className="t-body-small error-text" role="alert">{failureMessage(t, failure)}</p> : null;
};

/** Only a path inside this app may be opened after signing in. */
export const safeReturn = (value) => (typeof value === 'string' && /^\/(?![/\\])/.test(value) ? value : '/home');
const useReturnTo = () => useLocation().state?.from;

const LANGUAGES = (t) => [{ value: 'ar', label: t('languageArabic') }, { value: 'en', label: t('languageEnglish') }];

export function WelcomeScreen() {
  const { t, locale } = useApp();
  const from = useReturnTo();
  usePageTitle(null);
  // The intro comes once, before the first welcome.
  if (!seen('onboarding')) return <Navigate to="/onboarding" state={{ from }} replace />;
  const point = (icon, text) => (
    <li className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)', paddingBlock: 'var(--space-xs)' }}>
      <span className="mark" style={{ width: 36, height: 36, borderRadius: 'var(--radius-input)' }}><Icon name={icon} size={20} /></span>
      <span className="t-body-medium grow">{text}</span>
    </li>
  );
  return (
    <main id="content" className="auth-page stack stretch">
      <div className="row" style={{ justifyContent: 'flex-end' }}>
        <span className="t-label-medium muted">{t('language')}</span>
        <Segmented label={t('language')} options={LANGUAGES(t)} value={locale} onChange={(value) => setPref('locale', value)} />
      </div>
      <div className="stack center" style={{ alignItems: 'center', paddingBlock: 'var(--space-lg) var(--space-xl)' }}>
        <AppMark size={88} />
        <h1 className="t-display-small" style={{ paddingBlock: 'var(--space-lg) var(--space-xs)' }}>{t('appName')}</h1>
        <p className="t-body-large muted">{t('tagline')}</p>
      </div>
      <h2 className="t-title-large">{t('welcomeTitle')}</h2>
      <p className="t-body-medium muted" style={{ paddingBlock: 'var(--space-xs) var(--space-lg)' }}>{t('welcomeBody')}</p>
      <ul>
        {point('quiz_outlined', t('welcomePoint1'))}
        {point('lock_open_rounded', t('welcomePoint2'))}
        {point('offline_bolt_outlined', t('welcomePoint3'))}
      </ul>
      <div className="stack stretch gap-xs" style={{ paddingBlockStart: 'var(--space-xl)' }}>
        <Button icon="arrow_forward_rounded" to="/signup" state={{ from }}>{t('getStarted')}</Button>
        <Button variant="outlined" icon="extension_outlined" to="/activities">{t('browseActivities')}</Button>
        <div className="row wrap" style={{ justifyContent: 'center', gap: 0 }}><span className="t-body-medium muted">{t('haveAccount')}</span><Button variant="text" to="/login" state={{ from }}>{t('signIn')}</Button></div>
      </div>
    </main>
  );
}

export function LoginScreen() {
  const { t } = useApp();
  const from = useReturnTo();
  const navigate = useNavigate();
  const [form, setForm] = useState({ email: '', password: '' });
  const [checked, setChecked] = useState(false);
  const { busy, failure, run } = useAction();
  const errors = { email: validate.email(t, form.email), password: form.password ? null : t('requiredField') };
  async function submit(event) {
    event?.preventDefault();
    setChecked(true);
    if (errors.email || errors.password) return;
    if (await run(() => signIn(form))) navigate(safeReturn(from), { replace: true });
  }
  return (
    <AuthPage back title={t('loginTitle')} subtitle={t('loginSubtitle')}
      footer={<><span className="t-body-medium">{t('noAccount')}</span><Button variant="text" to="/signup" state={{ from }}>{t('signUp')}</Button></>}>
      <form className="stack stretch gap-md" onSubmit={submit} noValidate>
        <TextField label={t('email')} hint={t('emailHint')} type="email" autoComplete="username" dir="ltr" westernDigits
          value={form.email} onChange={(email) => setForm({ ...form, email })} error={checked ? errors.email : null} />
        <PasswordField label={t('password')} autoComplete="current-password" dir="ltr"
          value={form.password} onChange={(password) => setForm({ ...form, password })} error={checked ? errors.password : null} />
        <div className="row" style={{ justifyContent: 'flex-end', marginBlock: '-12px' }}><Button variant="text" to="/forgot">{t('forgotPassword')}</Button></div>
        <FormError failure={failure} />
        <Button type="submit" loading={busy}>{t('signIn')}</Button>
      </form>
    </AuthPage>
  );
}

export function SignupScreen() {
  const { t, locale } = useApp();
  const from = useReturnTo();
  const navigate = useNavigate();
  const [form, setForm] = useState({ name: '', email: '', password: '', classLevel: null, stream: null, terms: false });
  const [checked, setChecked] = useState(false);
  const { busy, failure, run } = useAction();
  const set = (name) => (value) => setForm((old) => ({ ...old, [name]: value }));
  const errors = {
    name: validate.name(t, form.name), email: validate.email(t, form.email), password: validate.password(t, form.password),
    classLevel: validate.classLevel(t, form.classLevel), terms: form.terms ? null : t('fieldTermsRequired'),
  };
  const shown = checked ? errors : {};
  async function submit(event) {
    event.preventDefault();
    setChecked(true);
    if (Object.values(errors).some(Boolean)) return;
    if (await run(() => signUp({ ...form, language: locale }))) navigate('/recovery', { replace: true, state: { from } });
  }
  return (
    <AuthPage back title={t('signupTitle')} subtitle={t('signupSubtitle')}
      footer={<><span className="t-body-medium">{t('haveAccount')}</span><Button variant="text" to="/login" state={{ from }}>{t('signIn')}</Button></>}>
      <form className="stack stretch gap-md" onSubmit={submit} noValidate>
        <TextField label={t('name')} hint={t('nameHint')} autoComplete="name" value={form.name} onChange={set('name')} error={shown.name} />
        <TextField label={t('email')} hint={t('emailHint')} type="email" autoComplete="email" dir="ltr" westernDigits value={form.email} onChange={set('email')} error={shown.email} />
        <PasswordField label={t('password')} helper={t('passwordHint')} autoComplete="new-password" dir="ltr" value={form.password} onChange={set('password')} error={shown.password} />
        <SelectField label={t('classLevel')} hint={t('classLevelHint')} value={form.classLevel} onChange={set('classLevel')} error={shown.classLevel}
          options={['secondary_1', 'secondary_2', 'secondary_3'].map((value) => ({ value, label: t(value.replace('_', '')) }))} />
        <SelectField label={t('stream')} noneLabel={t('streamNone')} value={form.stream} onChange={set('stream')}
          options={[{ value: 'science', label: t('streamScience') }, { value: 'literary', label: t('streamLiterary') }]} />
        <div className="stack gap-xxs" style={{ alignItems: 'flex-start' }}>
          <span className="t-label-large">{t('preferredLanguage')}</span>
          <Segmented label={t('preferredLanguage')} options={LANGUAGES(t)} value={locale} onChange={(value) => setPref('locale', value)} />
          <span className="t-body-small muted">{t('preferredLanguageHint')}</span>
        </div>
        <div>
          <Checkbox checked={form.terms} onChange={set('terms')}>
            <span className="t-body-medium">{t('termsAccept')} </span>
            <Link to="/terms" target="_blank" className="t-body-medium" style={{ color: 'var(--primary)', textDecoration: 'underline' }}>{t('terms')}</Link>
          </Checkbox>
          {shown.terms && <p className="t-body-small error-text" role="alert" style={{ paddingInlineStart: 'var(--space-md)' }}>{shown.terms}</p>}
        </div>
        <FormError failure={failure} />
        <Button type="submit" loading={busy}>{t('signUp')}</Button>
      </form>
    </AuthPage>
  );
}

/** The recovery code appears once, so leaving needs a clear "I saved it". */
export function RecoveryCodeScreen() {
  const { t } = useApp();
  const from = useReturnTo();
  const navigate = useNavigate();
  const { recoveryCode } = useSession();
  const [saved, setSaved] = useState(false);
  const finish = () => {
    navigate(safeReturn(from), { replace: true });
    clearRecoveryCode();
  };
  if (!recoveryCode) return <AuthPage title={t('recoveryCodeTitle')}><Button onClick={finish}>{t('continueLabel')}</Button></AuthPage>;
  return (
    <AuthPage title={t('recoveryCodeTitle')} subtitle={t('recoveryCodeBody')}>
      <div className="stack stretch gap-sm">
        <CopyField label={t('recoveryCode')} value={recoveryCode} display={groupCode(recoveryCode)} strong mono />
        <Notice tone="warning" icon="warning_amber_rounded">{t('recoveryCodeWarning')}</Notice>
        <Checkbox checked={saved} onChange={setSaved}>
          <span className="t-body-large" style={{ display: 'block' }}>{t('iSavedIt')}</span><span className="t-body-small muted">{t('recoverySavedHint')}</span>
        </Checkbox>
        <Button disabled={!saved} onClick={finish}>{t('continueLabel')}</Button>
      </div>
    </AuthPage>
  );
}

/** Two ways back in: a code by email, or the recovery code saved at sign-up. */
export function ForgotPasswordScreen() {
  const { t } = useApp();
  const navigate = useNavigate();
  const [form, setForm] = useState({ email: '', code: '', password: '' });
  const [sent, setSent] = useState(null);
  const [useSaved, setUseSaved] = useState(false);
  const [checked, setChecked] = useState(false);
  const [done, setDone] = useState(null);
  const { busy, failure, run } = useAction();
  const set = (name) => (value) => setForm((old) => ({ ...old, [name]: value }));
  const codeStep = useSaved || sent !== null;
  const errors = {
    email: validate.email(t, form.email),
    code: (useSaved ? validate.recoveryCode : validate.resetCode)(t, form.code),
    password: validate.password(t, form.password),
  };
  const shown = checked ? errors : {};
  const email = form.email.trim().toLowerCase();

  async function sendCode() {
    setChecked(true);
    if (errors.email) return;
    let seconds = 0;
    if (await run(async () => { seconds = await requestResetCode(form.email); })) {
      setSent(seconds);
      setChecked(false);
      snack(t('resetCodeSentTo', { email }));
    }
  }
  async function reset() {
    setChecked(true);
    if (errors.email || errors.code || errors.password) return;
    let newCode = null;
    const ok = await run(async () => {
      if (useSaved) newCode = await resetWithRecoveryCode({ email: form.email, recoveryCode: form.code, newPassword: form.password });
      else await resetWithCode({ email: form.email, code: form.code, newPassword: form.password });
    });
    if (ok) setDone({ code: newCode });
  }
  function switchWay() {
    setUseSaved(!useSaved);
    setChecked(false);
    set('code')('');
  }
  return (
    <AuthPage back="/login" title={t('forgotPasswordTitle')} subtitle={t(!codeStep ? 'forgotPasswordBody' : useSaved ? 'recoverySavedWay' : 'forgotPasswordCodeBody')}>
      <form className="stack stretch gap-md" noValidate onSubmit={(event) => { event.preventDefault(); void (codeStep ? reset() : sendCode()); }}>
        <TextField label={t('email')} hint={t('emailHint')} type="email" autoComplete="email" dir="ltr" westernDigits disabled={sent !== null && !useSaved}
          value={form.email} onChange={set('email')} error={shown.email} />
        {!codeStep ? (
          <>
            <FormError failure={failure} />
            <Button type="submit" loading={busy}>{t('sendResetCode')}</Button>
            <Button variant="text" wide onClick={switchWay}>{t('useSavedRecoveryCode')}</Button>
          </>
        ) : (
          <>
            {sent !== null && !useSaved && (
              <div className="t-body-small muted">
                <p>{t('resetCodeSentTo', { email })}</p>
                {sent > 0 && <p>{t('resetCodeExpiry', { minutes: Math.ceil(sent / 60) })}</p>}
              </div>
            )}
            <TextField label={t(useSaved ? 'recoveryCode' : 'resetCode')} hint={useSaved ? undefined : t('resetCodeHint')} dir="ltr" westernDigits
              autoComplete="one-time-code" inputMode={useSaved ? 'text' : 'numeric'} value={form.code} onChange={set('code')} error={shown.code} />
            <PasswordField label={t('newPassword')} hint={t('passwordHint')} autoComplete="new-password" dir="ltr" value={form.password} onChange={set('password')} error={shown.password} />
            <FormError failure={failure} />
            <Button type="submit" loading={busy}>{t('resetPassword')}</Button>
            <div className="stack stretch">
              <Button variant="text" wide disabled={busy} onClick={switchWay}>{t(useSaved ? 'useEmailedCode' : 'useSavedRecoveryCode')}</Button>
              {!useSaved && <Button variant="text" wide disabled={busy} onClick={sendCode}>{t('resendCode')}</Button>}
            </div>
          </>
        )}
      </form>
      {done && (
        <Dialog title={t('resetSuccessTitle')} actions={<Button wide={false} onClick={() => navigate('/login', { replace: true })}>{t('signIn')}</Button>}>
          <p>{t(done.code ? 'resetSuccessBody' : 'passwordChangedBody')}</p>
          {done.code && <CopyField label={t('recoveryCode')} value={done.code} display={groupCode(done.code)} strong mono />}
        </Dialog>
      )}
    </AuthPage>
  );
}
