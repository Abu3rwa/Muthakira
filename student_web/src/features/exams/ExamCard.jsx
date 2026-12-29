import { Link } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Chevron, ContentText, Icon } from '../../ui/index.jsx';
import { bookFamily } from '../../ui/manuscript.jsx';
import { classLabel } from '../profile/labels.js';

/** Whole hours read as hours, anything else as minutes. */
export const shortDuration = (t, minutes) => (minutes % 60 === 0 ? t('hoursShort', { count: minutes / 60 }) : t('minutesShort', { count: minutes }));

/** A paper in the archive: the subject's colour on its edge and the three facts a student decides on. */
export function ArchiveCard({ exam }) {
  const { t, fmt } = useApp();
  const fact = (icon, label) => <span className="m-meta"><Icon name={icon} size={13} />{label}</span>;
  return (
    <Link className={`archive-card book-${bookFamily(exam.subject)}`} to={`/exams/${exam.id}`}>
      <span className="row"><ContentText as="h3" className="m-item-title one-line grow follow">{exam.subject}</ContentText>
        {exam.is_free ? <span className="price free">{t('free')}</span> : exam.unlock_cost != null && <span className="price"><Icon name="monetization_on_outlined" size={14} />{t('creditsCount', { count: exam.unlock_cost })}</span>}
      </span>
      <span className="m-meta" style={{ display: 'block', paddingBlock: '3px 7px' }}>{[exam.session, classLabel(t, exam.class_level)].filter(Boolean).join(' · ')}</span>
      <span className="facts">
        {fact('format_list_numbered_rounded', t('questionCount', { count: exam.leaf_question_count ?? 0 }))}
        {fact('military_tech_outlined', t('totalMarks', { count: fmt.marks(exam.total_marks ?? 0) }))}
        {exam.duration_minutes > 0 && fact('schedule_rounded', shortDuration(t, exam.duration_minutes))}
      </span>
    </Link>
  );
}

/** The fuller card, where a student picks a paper to practise. */
export function ExamCard({ exam, trailing, onOpen }) {
  const { t, fmt } = useApp();
  const facts = [
    t('questionCount', { count: exam.leaf_question_count ?? 0 }), t('totalMarks', { count: fmt.marks(exam.total_marks ?? 0) }),
    exam.duration_minutes > 0 ? t('durationMinutes', { count: exam.duration_minutes }) : null,
  ].filter(Boolean).join(' · ');
  const Frame = onOpen ? 'button' : Link;
  return (
    <Frame className="card" {...(onOpen ? { type: 'button', onClick: onOpen } : { to: `/exams/${exam.id}` })}>
      <div className="row" style={{ alignItems: 'flex-start' }}><ContentText as="h3" className="t-title-large grow">{exam.subject}</ContentText>{trailing}</div>
      <ContentText as="p" className="t-body-small muted">{`${exam.session} ${exam.exam_year}`}</ContentText>
      <p className="t-label-small muted">{classLabel(t, exam.class_level)}</p>
      <p className="t-body-small muted" style={{ paddingBlock: 'var(--space-sm)' }}>{facts}</p>
      <hr className="divider" />
      <div className="row" style={{ paddingBlockStart: 'var(--space-xs)', gap: 2 }}>
        <span className="t-label-medium grow" style={{ fontWeight: 600, color: exam.is_free ? 'var(--success)' : 'var(--credit)' }}>{exam.is_free ? t('free') : t('creditsCount', { count: exam.unlock_cost ?? 0 })}</span>
        <span className="row t-label-large" style={{ gap: 2, color: 'var(--primary)' }}>{t('viewPaper')}<Chevron /></span>
      </div>
    </Frame>
  );
}
