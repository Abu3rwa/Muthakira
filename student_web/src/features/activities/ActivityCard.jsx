import { Link } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Chevron, ContentText, Icon } from '../../ui/index.jsx';
import { isPaid } from './activities.js';

const KINDS = {
  map: ['activityKindMap', 'public_outlined'], experiment: ['activityKindExperiment', 'science_outlined'], matching: ['activityKindMatching', 'extension_outlined'],
  fill_in: ['activityKindFillIn', 'edit_note_outlined'], other: ['activityKindOther', 'widgets_outlined'],
};
const DIFFICULTY = { easy: 'difficultyEasy', medium: 'difficultyMedium', hard: 'difficultyHard' };

export function useFacts(activity) {
  const { t, fmt } = useApp();
  const [kind, icon] = KINDS[activity.kind] ?? KINDS.other;
  const facts = [
    activity.subject?.name, t(kind),
    activity.minutes ? t('durationMinutes', { count: activity.minutes }) : null,
    DIFFICULTY[activity.difficulty] ? t(DIFFICULTY[activity.difficulty]) : null,
  ].filter(Boolean);
  const price = isPaid(activity) && activity.price_credits
    ? t('activityPrice', { credits: t('creditsCount', { count: activity.price_credits }), days: t('daysCount', { count: activity.duration_days ?? 0 }) })
    : null;
  const brief = [t(kind), activity.minutes ? t('activityMinutes', { minutes: fmt.integer(activity.minutes) }) : null].filter(Boolean).join(' · ');
  return { facts: facts.join(' · '), brief, icon, price };
}

export const AccessBadge = ({ activity }) => {
  const { t } = useApp();
  const locked = isPaid(activity);
  return <span className={`activity-badge t-label-small ${locked ? 'locked' : ''}`}><Icon name={locked ? 'lock_outline_rounded' : 'check_circle_outline_filled'} size={14} />{t(locked ? 'activityBadgeLocked' : 'activityBadgeFree')}</span>;
};

export function ActivityCard({ activity }) {
  const { t, fmt } = useApp();
  const { brief, icon } = useFacts(activity);
  return (
    <Link className="card" to={`/activities/${activity.id}`}>
      <div className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}>
        <span className="mark" style={{ width: 48, height: 48, borderRadius: 'var(--radius-card)' }}><Icon name={icon} size={24} /></span>
        <div className="grow stack" style={{ gap: 2 }}>
          <ContentText as="h3" className="t-title-medium two-lines">{activity.title}</ContentText>
          <p className="t-body-small muted one-line">{activity.subject?.name ?? t('activitiesGeneral')}</p>
          <p className="row wrap t-body-small muted" style={{ gap: '4px 8px', paddingBlockStart: 6 }}><AccessBadge activity={activity} />{brief}</p>
          {isPaid(activity) && activity.price_credits > 0 && activity.duration_days && <p className="t-body-small error-text">{t('activityLockedNote', { credits: fmt.integer(activity.price_credits), days: fmt.integer(activity.duration_days) })}</p>}
        </div>
        <span className="muted"><Chevron size={24} /></span>
      </div>
    </Link>
  );
}
