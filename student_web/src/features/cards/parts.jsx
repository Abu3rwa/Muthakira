import { useApp } from '../../core/l10n.js';
import { ContentText, Icon } from '../../ui/index.jsx';
import { waitLabel } from './cards.js';
import { GRADES, waitAfter } from './srs.js';

export const GRADE_NAMES = { again: 'studyRatingAgain', hard: 'studyRatingHard', good: 'studyRatingGood', easy: 'studyRatingEasy' };

/** Four ways to say how well it was known, each with when the card comes back. */
export function RatingGrid({ state, disabled, onRate }) {
  const { t } = useApp();
  return (
    <div className="rating-grid" role="group">
      {GRADES.map((grade) => (
        <button key={grade} type="button" className={`grade-${grade}`} disabled={disabled} onClick={() => onRate(grade)}>
          <span className="t-title-small">{t(GRADE_NAMES[grade])}</span><span className="t-label-small muted">{waitLabel(t, waitAfter(state, grade))}</span>
        </button>
      ))}
    </div>
  );
}

export const Tag = ({ children, strong }) => <ContentText className={`card-tag t-label-small ${strong ? 'strong' : ''}`}>{children}</ContentText>;

export const Finished = ({ title, children }) => (
  <>
    <span className="ink-primary round-mark"><Icon name="task_alt_rounded" size={56} /></span>
    <h2 className="t-headline-small">{title}</h2>
    {children}
  </>
);
