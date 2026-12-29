import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { api, errorPayload } from '../lib/api.js';
import Field from '../components/Field.jsx';
import Icon from '../components/Icon.jsx';
import { InlineError, Loading } from '../components/States.jsx';

const STATUS_CODES = {
  accepted: 'INVITATION_ALREADY_USED',
  revoked: 'INVITATION_REVOKED',
  expired: 'INVITATION_EXPIRED',
};

export default function TeacherInvitationPage() {
  const { t } = useTranslation();
  const [params] = useSearchParams();
  const token = params.get('token') ?? '';

  const [invitation, setInvitation] = useState(null);
  const [step, setStep] = useState('loading');
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [fieldErrors, setFieldErrors] = useState({});
  const [pending, setPending] = useState(false);
  const [error, setError] = useState(null);

  useEffect(() => {
    if (!token) {
      setError({ code: 'INVITATION_NOT_FOUND' });
      setStep('error');
      return undefined;
    }
    let active = true;
    (async () => {
      try {
        const data = await api.get(`/teacher-invitations/${encodeURIComponent(token)}`);
        if (!active) return;
        setInvitation(data);
        if (data?.valid) {
          setStep('form');
        } else {
          setError({ code: STATUS_CODES[data?.status] ?? 'INVITATION_NOT_FOUND' });
          setStep('error');
        }
      } catch (err) {
        if (!active) return;
        setError(errorPayload(err));
        setStep('error');
      }
    })();
    return () => {
      active = false;
    };
  }, [token]);

  const accept = async (event) => {
    event.preventDefault();
    const errors = {};
    if (!password) errors.password = t('login.passwordRequired');
    else if (password.length < 8) errors.password = t('inviteAccept.passwordShort');
    else if (password.length > 128) errors.password = t('inviteAccept.passwordLong');
    if (!confirm) errors.confirm = t('inviteAccept.confirmRequired');
    else if (confirm !== password) errors.confirm = t('inviteAccept.confirmMismatch');
    setFieldErrors(errors);
    if (Object.keys(errors).length) return;

    setPending(true);
    setError(null);
    try {
      await api.post(`/teacher-invitations/${encodeURIComponent(token)}/accept`, { password });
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

          {step === 'loading' ? <Loading label={t('inviteAccept.loading')} /> : null}

          {step === 'error' ? (
            <>
              <h2>{t('inviteAccept.title')}</h2>
              <InlineError error={error} />
              <Link className="btn btn--ghost btn--block" to="/login">
                {t('forgot.back')}
              </Link>
            </>
          ) : null}

          {step === 'form' ? (
            <>
              <div>
                <h2>{t('inviteAccept.title')}</h2>
                <p className="muted" style={{ fontSize: 'var(--text-sm)' }}>
                  {t('inviteAccept.subtitle')}
                </p>
              </div>

              <div className="notice">
                <Icon name="users" />
                <span>
                  {t('inviteAccept.joinedAs', {
                    name: invitation?.name ?? '',
                    email: invitation?.email ?? '',
                  })}
                </span>
              </div>

              <InlineError error={error} />

              <form onSubmit={accept} noValidate style={{ display: 'grid', gap: 'var(--space-4)' }}>
                <Field
                  label={t('inviteAccept.password')}
                  hint={t('inviteAccept.passwordHint')}
                  required
                  error={fieldErrors.password}
                  htmlFor="password"
                >
                  <input
                    id="password"
                    className="input"
                    type="password"
                    autoComplete="new-password"
                    value={password}
                    aria-invalid={Boolean(fieldErrors.password)}
                    onChange={(event) => setPassword(event.target.value)}
                  />
                </Field>

                <Field
                  label={t('inviteAccept.confirmPassword')}
                  required
                  error={fieldErrors.confirm}
                  htmlFor="confirmPassword"
                >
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
                  {pending ? t('inviteAccept.submitting') : t('inviteAccept.submit')}
                </button>
              </form>
            </>
          ) : null}

          {step === 'done' ? (
            <>
              <div className="notice notice--success" role="status">
                <Icon name="check" />
                <span>{t('inviteAccept.doneBody')}</span>
              </div>
              <h2>{t('inviteAccept.doneTitle')}</h2>
              <Link className="btn btn--primary btn--block" to="/login">
                {t('inviteAccept.signIn')}
              </Link>
            </>
          ) : null}
        </div>
      </section>
    </div>
  );
}
