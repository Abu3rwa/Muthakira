import { Link } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Chevron, ContentText } from '../../ui/index.jsx';
import { classLabel } from '../profile/AccountScreens.jsx';

/** One exam paper, on home and in the catalogue. */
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
