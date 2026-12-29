import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { api, errorPayload } from '../lib/api.js';
import Icon from './Icon.jsx';
import { ErrorState, Loading } from './States.jsx';

const REASONS = ['not_published', 'archived', 'invalid_html'];

// A different activity starts with fresh status and request guards.
export default function ActivityWebPreview({ activityId }) {
  return <WebPreviewStatus key={activityId} activityId={activityId} />;
}

function WebPreviewStatus({ activityId }) {
  const { t } = useTranslation();
  const headingId = useId();
  const requestId = useRef(0);
  const [view, setView] = useState({
    data: null,
    status: 'loading',
    loadError: null,
    saveError: null,
    saved: false,
  });
  const path = `/admin/web-activities/${encodeURIComponent(activityId)}`;

  const load = useCallback(async (keepSaveError = false) => {
    const request = ++requestId.current;
    setView((current) => ({
      ...current,
      status: 'loading',
      loadError: null,
      saveError: keepSaveError ? current.saveError : null,
      saved: false,
    }));
    try {
      const data = await api.get(path);
      if (request !== requestId.current) return;
      setView((current) => ({ ...current, data, status: 'ready' }));
    } catch (error) {
      if (request !== requestId.current) return;
      setView((current) => ({
        ...current, data: null, status: 'error', loadError: errorPayload(error),
      }));
    }
  }, [path]);

  useEffect(() => {
    load();
    return () => { requestId.current += 1; };
  }, [load]);

  const { data, status, loadError, saveError, saved } = view;
  const busy = status === 'loading' || status === 'saving';
  const ready = status === 'ready' && Number.isInteger(data?.version);
  const eligible = ready && data.eligible;
  const disabled = ready && data.disabled;
  const canEnable = ready && data.disabled && data.eligible;
  const canDisable = ready && data.eligible && !data.disabled;
  const reasonKey = REASONS.includes(data?.reason) ? data.reason : 'invalid_html';

  const save = async (enabled) => {
    if (enabled ? !canEnable : !canDisable) return;
    const request = ++requestId.current;
    setView((current) => ({ ...current, status: 'saving', saveError: null, saved: false }));
    try {
      const updated = await api.put(path, { enabled, expected_version: data.version });
      if (request !== requestId.current) return;
      setView({ data: updated, status: 'ready', loadError: null, saveError: null, saved: true });
    } catch (error) {
      if (request !== requestId.current) return;
      const normalized = errorPayload(error);
      setView((current) => ({ ...current, status: 'ready', saveError: normalized }));
      // Refresh after a conflict, but never retry the write on its own.
      if (normalized.status === 409) load(true);
    }
  };

  const saveErrorKey = saveError?.code === 'WEB_ACTIVITY_VERSION_CHANGED'
    ? 'versionChanged'
    : saveError?.code === 'WEB_ACTIVITY_NOT_ELIGIBLE' ? 'notEligibleError' : 'saveFailed';

  return (
    <section className="card" aria-labelledby={headingId} aria-busy={busy}>
      <div className="card__head">
        <Icon name="eye" />
        <h3 id={headingId}>{t('activities.webPreview.title')}</h3>
      </div>
      <div className="card__body stack stack--tight">
        <p className="field__hint">{t('activities.webPreview.independent')}</p>
        <p>{t('activities.webPreview.auto')}</p>
        <p>{t('activities.webPreview.trial')}</p>
        <div className="notice notice--warning">
          <Icon name="alert" />
          <span>{t('activities.webPreview.copyWarning')}</span>
        </div>

        {status === 'loading' ? <Loading label={t('activities.webPreview.loading')} /> : null}
        {loadError ? (
          <ErrorState error={loadError} title={t('activities.webPreview.loadFailed')} onRetry={() => load()} />
        ) : null}
        {data ? (
          <div className="stack" style={{ gap: 6 }}>
            {data.enabled === false ? (
              <div className="notice notice--warning">{t('activities.webPreview.globallyDisabled')}</div>
            ) : null}
            <p className="muted">{t('activities.webPreview.version', { version: data.version ?? '—' })}</p>
            {!eligible ? (
              <p role="status" className="stack" style={{ gap: 2 }}>
                <strong>{t('activities.webPreview.hidden')}</strong>
                <span className="muted">{t(`activities.webStates.reason.${reasonKey}`)}</span>
              </p>
            ) : (
              <p role="status">
                <span className={`badge ${disabled ? 'badge--warning' : 'badge--success'}`}>
                  {disabled ? t('activities.webPreview.paused') : t('activities.webPreview.live')}
                </span>
              </p>
            )}
            {eligible && data.stale ? <p className="field__hint">{t('activities.webPreview.staleHint')}</p> : null}
          </div>
        ) : null}

        <div className="row wrap" style={{ gap: 8 }}>
          {canEnable ? (
            <button type="button" className="btn btn--primary btn--sm" disabled={busy} onClick={() => save(true)}>
              {t('activities.webPreview.enable')}
            </button>
          ) : null}
          {canDisable ? (
            <button type="button" className="btn btn--outline btn--sm" disabled={busy} onClick={() => save(false)}>
              {t('activities.webPreview.disable')}
            </button>
          ) : null}
          {!loadError ? (
            <button type="button" className="btn btn--ghost btn--sm" disabled={busy} onClick={() => load()}>
              {t('app.refresh')}
            </button>
          ) : null}
        </div>
        {status === 'saving' ? <p role="status">{t('app.saving')}</p> : null}
        {saveError ? (
          <div className="notice notice--danger" role="alert">
            <Icon name="alert" />
            <span>{t(`activities.webPreview.${saveErrorKey}`)}</span>
          </div>
        ) : null}
        {saved ? <p role="status">{t('activities.webPreview.saved')}</p> : null}
      </div>
    </section>
  );
}
