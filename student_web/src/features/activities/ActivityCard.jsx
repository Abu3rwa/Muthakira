import { Link } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Badge, ContentText, Icon } from '../../ui/index.jsx';
import { isPaid } from './activities.js';

const KINDS = {
  map: ['kindMap', 'public_outlined'], experiment: ['kindExperiment', 'science_outlined'], matching: ['kindMatching', 'extension_outlined'],
  fill_in: ['kindFillIn', 'edit_note_outlined'], other: ['kindOther', 'auto_awesome_outlined'],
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
  return { facts: facts.join(' · '), icon, price, fmt };
}

export const AccessBadge = ({ activity }) => {
  const { t } = useApp();
  return isPaid(activity)
    ? <Badge tone="credit" icon="lock_outline_rounded">{activity.price_credits ? t('creditsCount', { count: activity.price_credits }) : t('locked')}</Badge>
    : <Badge tone="success" icon="lock_open_rounded">{t('free')}</Badge>;
};

export function ActivityCard({ activity }) {
  const { facts, icon } = useFacts(activity);
  return (
    <Link className="card" to={`/activities/${activity.id}`}>
      <div className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}>
        <span className="mark" style={{ width: 44, height: 44, borderRadius: 'var(--radius-input)' }}><Icon name={icon} size={24} /></span>
        <div className="grow stack gap-xxs">
          <ContentText as="h3" className="t-title-medium">{activity.title}</ContentText>
          <p className="t-body-small muted">{facts}</p>
          <div style={{ paddingBlockStart: 4 }}><AccessBadge activity={activity} /></div>
        </div>
      </div>
    </Link>
  );
}
