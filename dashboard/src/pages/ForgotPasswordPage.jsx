import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { api, errorPayload } from '../lib/api.js';
import Field from '../components/Field.jsx';
import Icon from '../components/Icon.jsx';
import { InlineError } from '../components/States.jsx';

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export default function ForgotPasswordPage() {
  const { t } = useTranslation();
  const [step, setStep] = useState('request');
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [expiresIn, setExpiresIn] = useState(0);
  const [fieldErrors, setFieldErrors] = useState({});
  const [pending, setPending] = useState(false);
  const [error, setError] = useState(null);

  const requestCode = async (event) => {
    event.preventDefault();
    const errors = {};
    const value = email.trim().toLowerCase();
    if (!value) errors.email = t('login.emailRequired');
    else if (!EMAIL_PATTERN.test(value)) errors.email = t('login.emailInvalid');
    setFieldErrors(errors);
    if (Object.keys(errors).length) return;

    setPending(true);
    setError(null);
    try {
      const data = await api.post('/auth/password/forgot', { email: value });
      setEmail(value);
      setExpiresIn(Number(data?.expires_in) || 0);
      setStep('reset');
    } catch (err) {
      setError(errorPayload(err));
    } finally {
      setPending(false);
    }
  };

  const resetPassword = async (event) => {
    event.preventDefault();
    const errors = {};
    const trimmedCode = code.trim();
    if (!trimmedCode) errors.code = t('forgot.codeRequired');
    else if (trimmedCode.length < 4 || trimmedCode.length > 12) errors.code = t('forgot.codeInvalid');
    if (!password) errors.password = t('login.passwordRequired');
    else if (password.length < 8) errors.password = t('forgot.passwordShort');
    else if (password.length > 128) errors.password = t('forgot.passwordLong');
    if (!confirm) errors.confirm = t('forgot.confirmRequired');
    else if (confirm !== password) errors.confirm = t('forgot.confirmMismatch');
    setFieldErrors(errors);
    if (Object.keys(errors).length) return;

    setPending(true);
    setError(null);
    try {
      await api.post('/auth/password/reset', {
        email,
        code: trimmedCode,
        newPassword: password,
      });
      setStep('done');
    } catch (err) {
      setError(errorPayload(err));
    } finally {
      setPending(false);
    }
  };

  return (
    <div className="login" style={{ gridTemplateColumns: 'minmax(0, 1fr)' }}>
      <section className="login__panel">
        <div className="login__form">
          <div className="row" style={{ gap: 12 }}>
            <span className="brand-mark" aria-hidden="true">
              <Icon name="paper" size={20} />
            </span>
            <span className="brand-text">
              <strong>{t('app.name')}</strong>
              <span>{t('app.tagline')}</span>
            </span>
          </div>

          {step === 'done' ? (
            <>
              <div className="notice notice--success" role="status">
                <Icon name="check" />
                <span>{t('forgot.doneBody')}</span>
              </div>
              <h2>{t('forgot.doneTitle')}</h2>
              <Link className="btn btn--primary btn--block" to="/login">
                {t('forgot.signIn')}
              </Link>
            </>
          ) : (
            <>
              <div>
                <h2>{t('forgot.title')}</h2>
                <p className="muted" style={{ fontSize: 'var(--text-sm)' }}>
                  {t('forgot.subtitle')}
                </p>
              </div>

              <InlineError error={error} />

              {step === 'request' ? (
                <form onSubmit={requestCode} noValidate style={{ display: 'grid', gap: 'var(--space-4)' }}>
                  <Field label={t('login.email')} required error={fieldErrors.email} htmlFor="email">
                    <input
                      id="email"
                      className="input ltr"
                      type="email"
                      inputMode="email"
                      autoComplete="username"
                      dir="ltr"
                      placeholder={t('login.emailPlaceholder')}
                      value={email}
                      aria-invalid={Boolean(fieldErrors.email)}
                      onChange={(event) => setEmail(event.target.value)}
                    />
                  </Field>

                  <button type="submit" className="btn btn--primary btn--block" disabled={pending}>
                    {pending ? <span className="spinner" aria-hidden="true" /> : <Icon name="mail" />}
                    {pending ? t('forgot.sending') : t('forgot.sendCode')}
                  </button>
                </form>
              ) : (
                <form onSubmit={resetPassword} noValidate style={{ display: 'grid', gap: 'var(--space-4)' }}>
                  <div className="notice" role="status">
                    <Icon name="mail" />
                    <span>
                      {t('forgot.sentTo', { email })}
                      {expiresIn > 0
                        ? ` ${t('forgot.expiry', { minutes: Math.ceil(expiresIn / 60) })}`
                        : ''}
                    </span>
                  </div>

                  <Field label={t('forgot.code')} hint={t('forgot.codeHint')} required error={fieldErrors.code} htmlFor="code">
                    <input
                      id="code"
                      className="input ltr"
                      inputMode="numeric"
                      autoComplete="one-time-code"
                      dir="ltr"
                      value={code}
                      aria-invalid={Boolean(fieldErrors.code)}
                      onChange={(event) => setCode(event.target.value)}
                    />
                  </Field>

                  <Field label={t('forgot.newPassword')} required error={fieldErrors.password} htmlFor="newPassword">
                    <input
                      id="newPassword"
                      className="input"
                      type="password"
                      autoComplete="new-password"
                      value={password}
                      aria-invalid={Boolean(fieldErrors.password)}
                      onChange={(event) => setPassword(event.target.value)}
                    />
                  </Field>

                  <Field label={t('forgot.confirmPassword')} required error={fieldErrors.confirm} htmlFor="confirmPassword">
                    <input
                      id="confirmPassword"
                      className="input"
                      type="password"
                      autoComplete="new-password"
                      value={confirm}
                      aria-invalid={Boolean(fieldErrors.confirm)}
                      onChange={(event) => setConfirm(event.target.value)}
                    />
                  </Field>

                  <button type="submit" className="btn btn--primary btn--block" disabled={pending}>
                    {pending ? <span className="spinner" aria-hidden="true" /> : <Icon name="lock" />}
                    {pending ? t('forgot.resetting') : t('forgot.resetPassword')}
                  </button>
                </form>
              )}

              <Link className="btn btn--ghost btn--block" to="/login">
                {t('forgot.back')}
              </Link>
            </>
          )}
        </div>
      </section>
    </div>
  );
}
