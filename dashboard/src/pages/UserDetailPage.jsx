import { useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { can } from '../app/permissions.js';
import {
  adjustCredits,
  blockUser,
  fetchUser,
  fetchUserDevices,
  grantCredits,
  overrideUserDevice,
  resendGiftEmail,
  unblockUser,
} from '../features/users/usersSlice.js';
import { confirmAction, toast } from '../app/feedback.js';
import { PAYMENT_TONES } from '../lib/constants.js';
import { formatCredits, formatDate, formatMoney } from '../lib/format.js';
import Badge from '../components/Badge.jsx';
import Field from '../components/Field.jsx';
import Icon from '../components/Icon.jsx';
import Modal from '../components/Modal.jsx';
import { DateCell, KeyValue, Ltr } from '../components/Data.jsx';
import { EmptyState, ErrorState, InlineError, Loading, NotFound } from '../components/States.jsx';

export default function UserDetailPage() {
  const { t, i18n } = useTranslation();
  const { id } = useParams();
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const detail = useAppSelector((state) => state.users.detail);
  const devicesState = useAppSelector((state) => state.users.devices);
  const record = detail.byId[id];
  const devices = devicesState.byUser[id];
  const role = useAppSelector((state) => state.auth.user?.role);
  const canWrite = can(role, 'users.write');
  const canCredits = can(role, 'credits.write');
  const [blockOpen, setBlockOpen] = useState(false);
  const [reason, setReason] = useState('');
  const [reasonError, setReasonError] = useState(null);
  const [creditsOpen, setCreditsOpen] = useState(false);
  const [mode, setMode] = useState('grant');
  const [amount, setAmount] = useState('');
  const [creditReason, setCreditReason] = useState('');
  const [expiryDays, setExpiryDays] = useState('');
  const [notifyStudent, setNotifyStudent] = useState(true);
  const [pendingGift, setPendingGift] = useState(null);
  const [creditError, setCreditError] = useState(null);
  const [overrideOpen, setOverrideOpen] = useState(false);
  const [targetDevice, setTargetDevice] = useState('');
  const [overrideReason, setOverrideReason] = useState('');
  const [overrideError, setOverrideError] = useState(null);

  useEffect(() => {
    dispatch(fetchUser(id));
    if (role === 'owner') dispatch(fetchUserDevices(id));
  }, [dispatch, id, role]);

  if (detail.status === 'loading' && !record) return <div className="page"><Loading /></div>;

  if (detail.status === 'error' && !record) {
    return (
      <div className="page">
        <div className="card">
          {detail.error?.status === 404 ? (
            <NotFound />
          ) : (
            <ErrorState error={detail.error} onRetry={() => dispatch(fetchUser(id))} />
          )}
        </div>
      </div>
    );
  }

  if (!record) return <div className="page"><Loading /></div>;

  const { user, profile, wallet, ledger = [], payments = [], unlocks_count: unlocks = 0 } = record;
  const isStudent = user.kind === 'student';

  const submitBlock = async (event) => {
    event.preventDefault();
    const trimmed = reason.trim();
    if (trimmed.length < 2) {
      setReasonError(t('users.blockReasonRequired'));
      return;
    }
    setReasonError(null);
    try {
      await dispatch(blockUser({ id, reason: trimmed })).unwrap();
      setBlockOpen(false);
      setReason('');
      dispatch(toast(t('users.blockedDone'), 'warning'));
    } catch {
      /* surfaced in the modal */
    }
  };

  const unblock = () => {
    dispatch(
      confirmAction(
        { title: t('users.confirmUnblock'), body: t('users.confirmUnblockBody'), confirmLabel: t('users.unblock') },
        async () => {
          try {
            await dispatch(unblockUser(id)).unwrap();
            dispatch(toast(t('users.unblockedDone'), 'success'));
          } catch {
            dispatch(toast(t('app.errorTitle'), 'danger'));
          }
        },
      ),
    );
  };

  const closeCredits = () => {
    setCreditsOpen(false);
    setCreditError(null);
    setPendingGift(null);
  };

  const submitCredits = (event) => {
    event.preventDefault();
    const value = Number(amount);
    if (!Number.isInteger(value) || value === 0 || (mode === 'grant' && value < 0)) {
      setCreditError(t(mode === 'grant' ? 'users.grantAmountInvalid' : 'users.adjustAmountInvalid'));
      return;
    }
    if (mode === 'grant' && value > 1000) {
      setCreditError(t('users.grantLimit'));
      return;
    }
    const trimmedReason = creditReason.trim();
    if (trimmedReason.length < 2) {
      setCreditError(t('users.creditReasonRequired'));
      return;
    }
    let days = null;
    if (mode === 'grant') {
      days = Number(expiryDays);
      if (expiryDays.trim() === '' || !Number.isInteger(days) || days < 1 || days > 3650) {
        setCreditError(t('users.expiryInvalid'));
        return;
      }
    }
    setCreditError(null);
    const label = t(mode === 'grant' ? 'users.grantCredits' : 'users.adjustCredits');
    dispatch(
      confirmAction(
        {
          title: label,
          body: t(mode === 'grant' ? 'users.confirmGrant' : 'users.confirmAdjust', {
            credits: value,
            name: user.name,
          }),
          confirmLabel: label,
          tone: mode === 'grant' ? 'success' : 'warning',
        },
        async () => {
          try {
            if (mode === 'grant') {
              const result = await dispatch(
                grantCredits({
                  userId: id,
                  credits: value,
                  reason: trimmedReason,
                  expiresInDays: days,
                  notifyStudent: notifyStudent && Boolean(user.email),
                }),
              ).unwrap();
              dispatch(fetchUser(id));
              const emailStatus = result?.email?.status;
              if (emailStatus === 'failed') {
                setPendingGift({
                  lotId: result.lot_id,
                  message: result.email.message ?? t('users.giftEmailUnknown'),
                });
                return;
              }
              closeCredits();
              setAmount('');
              setCreditReason('');
              dispatch(
                toast(
                  emailStatus === 'sent'
                    ? t('users.giftEmailSent')
                    : emailStatus === 'no_email'
                      ? t('users.giftEmailNoAddress')
                      : t('users.creditsSaved'),
                  emailStatus === 'no_email' ? 'warning' : 'success',
                ),
              );
              return;
            }
            await dispatch(adjustCredits({ userId: id, amount: value, reason: trimmedReason })).unwrap();
            closeCredits();
            setAmount('');
            setCreditReason('');
            dispatch(fetchUser(id));
            dispatch(toast(t('users.creditsSaved'), 'success'));
          } catch {
            /* the slice keeps the error for the modal */
          }
        },
      ),
    );
  };

  const retryGiftEmail = async () => {
    try {
      const result = await dispatch(resendGiftEmail({ userId: id, lotId: pendingGift.lotId })).unwrap();
      const emailStatus = result?.email?.status;
      if (emailStatus === 'sent') {
        closeCredits();
        dispatch(toast(t('users.giftEmailRetried'), 'success'));
      } else if (emailStatus === 'no_email') {
        closeCredits();
        dispatch(toast(t('users.giftEmailNoAddress'), 'warning'));
      } else {
        setPendingGift((current) => (
          current ? { ...current, message: result?.email?.message ?? t('users.giftEmailUnknown') } : current
        ));
      }
    } catch (error) {
      setPendingGift((current) => (
        current ? { ...current, message: error?.message ?? t('users.giftEmailUnknown') } : current
      ));
    }
  };

  const submitOverride = async (event) => {
    event.preventDefault();
    if (!targetDevice) {
      setOverrideError(t('users.devices.overrideDeviceRequired'));
      return;
    }
    const trimmed = overrideReason.trim();
    if (trimmed.length < 4) {
      setOverrideError(t('users.devices.overrideReasonRequired'));
      return;
    }
    setOverrideError(null);
    try {
      await dispatch(overrideUserDevice({ userId: id, device_id: targetDevice, reason: trimmed })).unwrap();
      dispatch(fetchUserDevices(id));
      dispatch(toast(t('users.devices.overrideDone'), 'success'));
      setOverrideOpen(false);
      setTargetDevice('');
      setOverrideReason('');
    } catch {
      /* the slice keeps the error for the modal */
    }
  };

  const binding = devices?.binding;
  const approved = binding?.device;
  const knownDevices = devices?.devices ?? [];
  const history = devices?.history ?? [];

  return (
    <div className="page">
      <div className="page-head">
        <div className="page-head__title">
          <h1 className="row">
            {user.name}
            <Badge tone={user.status === 'active' ? 'success' : 'danger'}>
              {user.status === 'active' ? t('users.active') : t('users.blocked')}
            </Badge>
            <Badge tone={user.kind === 'admin' ? 'info' : 'neutral'} plain>
              {t(`userKind.${user.kind}`)}
            </Badge>
          </h1>
          <p>
            <Ltr className="mono">{user.email ?? '—'}</Ltr>
            {user.phone ? (
              <>
                {' · '}
                <Ltr className="mono">{user.phone}</Ltr>
              </>
            ) : null}
            {user.role && user.kind === 'admin' ? ` · ${t(`roles.${user.role}`)}` : ''}
          </p>
        </div>
        <div className="page-head__actions">
          <button type="button" className="btn btn--ghost btn--sm" onClick={() => navigate('/users')}>
            <Icon name="chevronRight" size={14} className="flip-rtl" />
            {t('app.back')}
          </button>
          {isStudent ? (
            <>
              {canCredits ? (
                <button
                  type="button"
                  className="btn btn--outline btn--sm"
                  disabled={detail.saving}
                  onClick={() => {
                    setMode('grant');
                    setAmount('');
                    setCreditReason('');
                    setExpiryDays('30');
                    setNotifyStudent(true);
                    setPendingGift(null);
                    setCreditError(null);
                    setCreditsOpen(true);
                  }}
                >
                  <Icon name="wallet" size={14} />
                  {t('users.credits')}
                </button>
              ) : null}
              {canWrite ? (
                user.status === 'active' ? (
                  <button
                    type="button"
                    className="btn btn--danger btn--sm"
                    disabled={detail.saving}
                    onClick={() => setBlockOpen(true)}
                  >
                    <Icon name="lock" size={14} />
                    {t('users.block')}
                  </button>
                ) : (
                  <button type="button" className="btn btn--success btn--sm" disabled={detail.saving} onClick={unblock}>
                    <Icon name="check" size={14} />
                    {t('users.unblock')}
                  </button>
                )
              ) : (
                <span className="muted" style={{ fontSize: 'var(--text-sm)' }}>{t('users.readOnlyAccount')}</span>
              )}
            </>
          ) : (
            <span className="muted" style={{ fontSize: 'var(--text-sm)' }}>{t('users.adminAccount')}</span>
          )}
        </div>
      </div>

      <InlineError error={detail.status === 'error' ? detail.error : null} />

      {user.status === 'blocked' ? (
        <div className="notice notice--danger">
          <Icon name="lock" />
          <span>
            <strong>{t('users.blockedReason')}: </strong>
            {user.blocked_reason ?? '—'} · {formatDate(user.blocked_at, i18n.language)}
          </span>
        </div>
      ) : null}

      <div className="metric-grid">
        <div className="metric metric--amber">
          <div className="metric__label">{t('users.available')}</div>
          <div className="metric__value">{formatCredits(wallet?.available ?? 0, i18n.language)}</div>
          <div className="metric__hint">
            {t('users.balance')}: {formatCredits(wallet?.balance ?? 0, i18n.language)}
          </div>
        </div>
        <div className="metric metric--electric">
          <div className="metric__label">{t('users.reserved')}</div>
          <div className="metric__value">{formatCredits(wallet?.reserved ?? 0, i18n.language)}</div>
          <div className="metric__hint">
            {t('users.nextExpiry')}: {formatDate(wallet?.next_expiry_at, i18n.language, { withTime: false })}
          </div>
        </div>
        <div className="metric metric--acid">
          <div className="metric__label">{t('users.unlocks')}</div>
          <div className="metric__value">{formatCredits(unlocks, i18n.language)}</div>
          <div className="metric__hint">{t('exams.title')}</div>
        </div>
        <div className="metric metric--magenta">
          <div className="metric__label">{t('users.payments')}</div>
          <div className="metric__value">{formatCredits(payments.length, i18n.language)}</div>
          <div className="metric__hint">{t('users.lastLogin')}: {formatDate(user.last_login_at, i18n.language)}</div>
        </div>
      </div>

      <div className="split">
        <div className="card">
          <div className="card__head">
            <Icon name="history" />
            <h2 className="grow">{t('users.ledger')}</h2>
            <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>{t('app.rows', { count: ledger.length })}</span>
          </div>
          <div className="card__body card__body--flush">
            {ledger.length === 0 ? (
              <EmptyState text={t('users.noLedger')} />
            ) : (
              <div className="table-wrap" style={{ maxHeight: 420, border: 0, borderRadius: 0, boxShadow: 'none' }}>
                <table className="table table--responsive">
                  <thead>
                    <tr>
                      <th>{t('users.entryType')}</th>
                      <th className="num">{t('users.amount')}</th>
                      <th>{t('users.reason')}</th>
                      <th>{t('users.date')}</th>
                    </tr>
                  </thead>
                  <tbody>
                    {ledger.map((entry) => (
                      <tr key={entry.id}>
                        <td data-label={t('users.entryType')}>
                          {t(`ledgerType.${entry.entry_type}`, { defaultValue: entry.entry_type })}
                        </td>
                        <td className="num" data-label={t('users.amount')}>
                          <span className={entry.amount >= 0 ? 'ledger-amount--in' : 'ledger-amount--out'}>
                            {entry.amount > 0 ? '+' : ''}
                            {formatCredits(entry.amount, i18n.language)}
                          </span>
                        </td>
                        <td data-label={t('users.reason')}>
                          <Ltr className="mono">{entry.reason ?? '—'}</Ltr>
                        </td>
                        <td data-label={t('users.date')}>
                          <DateCell value={entry.created_at} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        </div>

        <div className="stack">
          <div className="card">
            <div className="card__head">
              <Icon name="users" />
              <h2 className="grow">{t('users.profile')}</h2>
            </div>
            <div className="card__body">
              <KeyValue
                items={[
                  [t('app.id'), <Ltr className="mono">{user.id}</Ltr>],
                  [t('users.classLevel'), profile?.class_level ?? '—'],
                  [t('users.stream'), profile?.stream ?? '—'],
                  [
                    t('users.language'),
                    profile?.language ? (profile.language === 'ar' ? t('app.arabic') : t('app.english')) : '—',
                  ],
                  [t('users.joined'), <DateCell value={user.created_at} />],
                  [t('users.lastLogin'), <DateCell value={user.last_login_at} />],
                ]}
              />
            </div>
          </div>

          {isStudent ? (
            <div className="card">
              <div className="card__head">
                <Icon name="lock" />
                <h2 className="grow">{t('users.devices.title')}</h2>
                {role === 'owner' && knownDevices.length ? (
                  <button
                    type="button"
                    className="btn btn--outline btn--sm"
                    onClick={() => {
                      setOverrideError(null);
                      setOverrideOpen(true);
                    }}
                  >
                    <Icon name="refresh" size={14} />
                    {t('users.devices.override')}
                  </button>
                ) : null}
              </div>
              <div className="card__body">
                {devicesState.status === 'error' && !devices ? (
                  <p className="muted">{t('users.devices.loadFailed')}</p>
                ) : null}
                {devices && !approved ? <p className="muted">{t('users.devices.none')}</p> : null}
                {approved ? (
                  <KeyValue
                    items={[
                      [t('users.devices.label'), approved.label ?? t('users.devices.unnamed')],
                      [t('users.devices.platform'), approved.platform ?? '—'],
                      [t('users.devices.activated'), <DateCell value={binding.activated_at} withTime={false} />],
                      [
                        t('users.devices.nextTransfer'),
                        binding.can_transfer ? t('users.devices.now') : <DateCell value={binding.next_transfer_at} withTime={false} />,
                      ],
                      [t('users.devices.lastSeen'), <DateCell value={approved.last_seen_at} withTime={false} />],
                    ]}
                  />
                ) : null}
                {history.length ? (
                  <div className="stack stack--tight">
                    <h3 className="field__label">{t('users.devices.historyTitle')}</h3>
                    <ul className="stack stack--tight">
                      {history.map((entry) => (
                        <li
                          key={entry._id ?? `${entry.kind}-${entry.created_at}`}
                          className="row row--between"
                        >
                          <span>
                            {t(`users.devices.kind_.${entry.kind}`, { defaultValue: entry.kind })}
                            {entry.reason ? <span className="muted"> · {entry.reason}</span> : null}
                          </span>
                          <DateCell value={entry.created_at} />
                        </li>
                      ))}
                    </ul>
                  </div>
                ) : null}
                <p className="field__hint">{t('users.devices.hint')}</p>
              </div>
            </div>
          ) : null}

          <div className="card">
            <div className="card__head">
              <Icon name="wallet" />
              <h2 className="grow">{t('users.payments')}</h2>
            </div>
            <div className="card__body card__body--flush">
              {payments.length === 0 ? (
                <EmptyState text={t('users.noPayments')} icon="wallet" />
              ) : (
                <ul className="stack stack--tight" style={{ padding: 'var(--space-3)' }}>
                  {payments.map((payment) => (
                    <li key={payment.id} className="row row--between" style={{ gap: 'var(--space-2)' }}>
                      <Link to={`/payments/${payment.id}`} className="mono">
                        {payment.payment_code}
                      </Link>
                      <span className="muted nowrap" style={{ fontSize: 'var(--text-xs)' }}>
                        {formatMoney(payment.expected_amount_sdg, i18n.language)}
                      </span>
                      <Badge tone={PAYMENT_TONES[payment.status] ?? 'neutral'}>
                        {t(`paymentStatus.${payment.status}`)}
                      </Badge>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </div>
        </div>
      </div>

      {blockOpen ? (
        <Modal
          title={t('users.confirmBlock')}
          description={t('users.confirmBlockBody')}
          onClose={() => setBlockOpen(false)}
          labelledBy="block-user-title"
          footer={
            <>
              <button type="button" className="btn btn--ghost" onClick={() => setBlockOpen(false)}>
                {t('app.cancel')}
              </button>
              <button type="submit" form="block-user-form" className="btn btn--danger" disabled={detail.saving}>
                {detail.saving ? <span className="spinner" aria-hidden="true" /> : null}
                {detail.saving ? t('users.blocking') : t('users.block')}
              </button>
            </>
          }
        >
          <form id="block-user-form" className="stack" onSubmit={submitBlock} noValidate>
            <InlineError error={detail.error} />
            <Field label={t('users.blockReason')} required error={reasonError} htmlFor="block-reason">
              <textarea
                id="block-reason"
                className="textarea"
                value={reason}
                maxLength={500}
                aria-invalid={Boolean(reasonError)}
                onChange={(event) => setReason(event.target.value)}
              />
            </Field>
          </form>
        </Modal>
      ) : null}
      {creditsOpen ? (
        <Modal
          title={t('users.credits')}
          description={t('users.creditsBody', { name: user.name })}
          onClose={detail.saving ? undefined : closeCredits}
          labelledBy="credits-user-title"
          footer={
            pendingGift ? (
              <>
                <button type="button" className="btn btn--ghost" onClick={closeCredits} disabled={detail.saving}>
                  {t('app.close')}
                </button>
                <button type="button" className="btn btn--primary" onClick={retryGiftEmail} disabled={detail.saving}>
                  {detail.saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="mail" />}
                  {t('users.giftEmailRetry')}
                </button>
              </>
            ) : (
              <>
                <button type="button" className="btn btn--ghost" onClick={closeCredits} disabled={detail.saving}>
                  {t('app.cancel')}
                </button>
                <button type="submit" form="credits-user-form" className="btn btn--primary" disabled={detail.saving}>
                  {detail.saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="wallet" />}
                  {t(mode === 'grant' ? 'users.grantCredits' : 'users.adjustCredits')}
                </button>
              </>
            )
          }
        >
          {pendingGift ? (
            <div className="stack">
              <div className="notice notice--warning">
                <Icon name="alert" />
                <span>{t('users.giftEmailFailed', { message: pendingGift.message })}</span>
              </div>
              <p className="field__hint">{t('users.giftEmailFailedHint')}</p>
            </div>
          ) : (
            <form id="credits-user-form" className="stack" onSubmit={submitCredits} noValidate>
              <InlineError error={detail.error} />
              <div className="tabs" role="tablist" aria-label={t('users.credits')}>
                <button
                  type="button"
                  role="tab"
                  aria-selected={mode === 'grant'}
                  className={`tab${mode === 'grant' ? ' tab--active' : ''}`}
                  onClick={() => {
                    setMode('grant');
                    setCreditError(null);
                  }}
                >
                  {t('users.grantCredits')}
                </button>
                <button
                  type="button"
                  role="tab"
                  aria-selected={mode === 'adjust'}
                  className={`tab${mode === 'adjust' ? ' tab--active' : ''}`}
                  onClick={() => {
                    setMode('adjust');
                    setCreditError(null);
                  }}
                >
                  {t('users.adjustCredits')}
                </button>
              </div>
              <p className="field__hint">{t(mode === 'grant' ? 'users.grantHint' : 'users.adjustHint')}</p>
              {creditError ? (
                <span className="field__error" role="alert">
                  {creditError}
                </span>
              ) : null}
              <Field label={t('users.creditsAmount')} required htmlFor="credits-amount">
                <input
                  id="credits-amount"
                  className="input num ltr"
                  type="number"
                  inputMode="numeric"
                  step={1}
                  min={mode === 'grant' ? 1 : undefined}
                  max={mode === 'grant' ? 1000 : 1000000}
                  value={amount}
                  aria-invalid={Boolean(creditError)}
                  onChange={(event) => setAmount(event.target.value)}
                />
              </Field>
              {mode === 'grant' ? (
                <>
                  <Field label={t('users.expiryDays')} required htmlFor="credits-expiry">
                    <input
                      id="credits-expiry"
                      className="input num ltr"
                      type="number"
                      inputMode="numeric"
                      step={1}
                      min={1}
                      max={3650}
                      value={expiryDays}
                      placeholder="30"
                      onChange={(event) => setExpiryDays(event.target.value)}
                    />
                  </Field>
                  <label
                    className="row"
                    style={{ gap: 8, alignItems: 'flex-start', cursor: user.email ? 'pointer' : 'default' }}
                  >
                    <input
                      type="checkbox"
                      checked={notifyStudent && Boolean(user.email)}
                      disabled={!user.email}
                      onChange={(event) => setNotifyStudent(event.target.checked)}
                    />
                    <span>
                      {t('users.giftEmail')}
                      <span className="field__hint" style={{ display: 'block' }}>
                        {user.email ? t('users.giftEmailHint') : t('users.giftEmailNoAddressHint')}
                      </span>
                    </span>
                  </label>
                </>
              ) : null}
              <Field label={t('users.creditReason')} required htmlFor="credits-reason">
                <textarea
                  id="credits-reason"
                  className="textarea"
                  rows={3}
                  maxLength={500}
                  value={creditReason}
                  placeholder={t('users.creditReasonHint')}
                  onChange={(event) => setCreditReason(event.target.value)}
                />
              </Field>
            </form>
          )}
        </Modal>
      ) : null}
      {overrideOpen ? (
        <Modal
          title={t('users.devices.overrideTitle')}
          description={t('users.devices.overrideBody', { name: user.name })}
          onClose={devicesState.saving ? undefined : () => setOverrideOpen(false)}
          labelledBy="device-override-title"
          footer={
            <>
              <button
                type="button"
                className="btn btn--ghost"
                onClick={() => setOverrideOpen(false)}
                disabled={devicesState.saving}
              >
                {t('app.cancel')}
              </button>
              <button type="submit" form="device-override-form" className="btn btn--primary" disabled={devicesState.saving}>
                {devicesState.saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="refresh" />}
                {t('users.devices.override')}
              </button>
            </>
          }
        >
          <form id="device-override-form" className="stack" onSubmit={submitOverride} noValidate>
            <InlineError error={devicesState.error} />
            <Field label={t('users.devices.target')} required htmlFor="device-target">
              <select
                id="device-target"
                className="select"
                value={targetDevice}
                onChange={(event) => setTargetDevice(event.target.value)}
              >
                <option value="">{t('users.devices.chooseDevice')}</option>
                {knownDevices.map((device) => (
                  <option key={device.id} value={device.id}>
                    {device.label ?? t('users.devices.unnamed')} · {device.platform}
                  </option>
                ))}
              </select>
            </Field>
            <Field
              label={t('users.devices.reason')}
              required
              hint={t('users.devices.reasonHint')}
              htmlFor="device-reason"
            >
              <textarea
                id="device-reason"
                className="textarea"
                rows={3}
                maxLength={500}
                value={overrideReason}
                onChange={(event) => setOverrideReason(event.target.value)}
              />
            </Field>
            {overrideError ? (
              <p className="field__error" role="alert">
                {overrideError}
              </p>
            ) : null}
          </form>
        </Modal>
      ) : null}
    </div>
  );
}