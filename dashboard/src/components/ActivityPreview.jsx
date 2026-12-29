import { useTranslation } from 'react-i18next';
import ActivityFrame from './ActivityFrame.jsx';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';
import { InlineError, Loading } from './States.jsx';

export default function ActivityPreview({ activity, htmlState, onClose, onRetry }) {
  const { t } = useTranslation();
  const loaded = htmlState.id === activity.id && htmlState.status === 'ready';
  const loading = htmlState.id === activity.id && htmlState.status === 'loading';
  const error = htmlState.id === activity.id ? htmlState.error : null;

  return (
    <Modal
      title={activity.title}
      description={activity.instructions}
      onClose={onClose}
      wide
      portal
      footer={(
        <button type="button" className="btn btn--outline" onClick={onClose}>
          {t('app.close')}
        </button>
      )}
    >
      <div className="stack">
        <div className="row" style={{ flexWrap: 'wrap', gap: 8 }}>
          <span className="badge badge--neutral">
            {activity.subject?.name ?? t('activities.general')}
          </span>
          <span className="badge badge--plain">{t(`activities.kind.${activity.kind}`)}</span>
          {activity.minutes != null ? (
            <span className="badge badge--plain">{t('activities.minutesBadge', { count: activity.minutes })}</span>
          ) : null}
          <span className="badge badge--plain">{t(`activities.tracking.${activity.tracking}`)}</span>
          <span className={`badge ${activity.status === 'published' ? 'badge--success' : 'badge--neutral'}`}>
            {t(`activities.status.${activity.status}`)}
          </span>
        </div>

        <p className="muted" style={{ margin: 0, fontSize: 'var(--text-sm)' }}>
          {t('activities.preview.phoneWidth', { width: 390 })}
        </p>

        <div className="device-frame">
          {loading ? <Loading label={t('activities.preview.loading')} /> : null}
          {error ? (
            <div className="stack" style={{ padding: 12 }}>
              <InlineError error={error} />
              {onRetry ? (
                <button type="button" className="btn btn--outline btn--sm" onClick={onRetry}>
                  <Icon name="refresh" size={14} />
                  {t('activities.preview.retry')}
                </button>
              ) : null}
            </div>
          ) : null}
          {loaded ? <ActivityFrame html={htmlState.html} title={activity.title} /> : null}
        </div>
      </div>
    </Modal>
  );
}
