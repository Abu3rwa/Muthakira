import { useEffect, useRef, useState } from 'react';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { playAnswer } from '../../core/sound.js';
import { Button, Dialog, Icon, snack } from '../../ui/index.jsx';
import { RichText } from '../content/RichText.jsx';
import { criterionText, keyLines } from '../exams/exams.js';
import { refreshWallet } from '../wallet/wallet.js';
import { creditOf, isObjective, markingNow } from './answers.js';
import { aiGrade, selfMark } from './practice.js';

const LOOKS = {
  pending: { tone: 'tone-info', icon: 'schedule_rounded' },
  full: { tone: 'tone-success', icon: 'check_circle_outline_filled' },
  partial: { tone: 'tone-warning', icon: 'donut_large_rounded' },
  zero: { tone: 'tone-danger', icon: 'cancel_outlined' },
};

/** What an answer earned, in words. */
export function useCreditLabel() {
  const { t, fmt } = useApp();
  return (record, total) => {
    const credit = creditOf(record, total);
    if (credit === 'pending') return t(record.marking_status === 'pending_ai' ? 'pendingAi' : 'pendingSelf');
    if (credit === 'partial') return t('partlyCorrect', { awarded: fmt.marks(record.awarded_marks), total: fmt.marks(total) });
    return t(credit === 'full' ? 'correct' : 'incorrect');
  };
}

const Part = ({ title, children }) => <div><h3 className="t-label-large">{title}</h3>{children}</div>;

/** Right, partly right or wrong, with the key and the reason once they are known. */
export function Verdict({ record, question, language }) {
  const { t } = useApp();
  const label = useCreditLabel();
  const credit = creditOf(record, question.marks);
  const { tone, icon } = LOOKS[credit];
  const lines = keyLines(record.key, { ...question, language });
  const explanation = record.explanation?.trim();
  const model = record.model_answer?.trim();
  return (
    <section className={`marking status-panel stack stretch gap-sm ${tone}`} role="status">
      <p className="row t-title-small" style={{ alignItems: 'flex-start' }}>{credit === 'full' ? <CheckBloom /> : <Icon name={icon} size={20} />}<span className="grow"><span style={{ display: 'block' }}>{label(record, question.marks)}</span>{isObjective(question) && credit !== 'pending' && <span className="instant t-label-small">{t('objectiveInstantTag')}</span>}</span></p>
      {(explanation || lines.length > 0 || model) && (
        <div className="stack stretch gap-sm on-panel">
          {explanation && <Part title={t('explanation')}><RichText className="t-body-medium roomy">{explanation}</RichText></Part>}
          {lines.length > 0 && <Part title={t('answerKey')}>{lines.map((line, index) => <RichText key={index} className="reading">{line}</RichText>)}</Part>}
          {model && <Part title={t('modelAnswer')}><RichText className="reading">{model}</RichText></Part>}
        </div>
      )}
    </section>
  );
}

/** Everything the server said about one answer, and whatever is still to do. */
export function Marking({ attemptId, record, question, language, offer, batch, onChange }) {
  const { t } = useApp();
  // The note about AI marking says all there is while an answer waits for it.
  const waitsForAi = record.marking_status === 'pending_ai';
  const selfMark = record.marking_status === 'pending_self' || (waitsForAi && !batch && !offer?.enabled && !markingNow(record));
  return (
    <div className="stack stretch gap-sm">
      <Verdict record={record} question={question} language={language} />
      {selfMark && <SelfMark record={record} total={question.marks} onChange={onChange} />}
      {(waitsForAi || record.marking_method === 'ai_rubric') && <AiMark attemptId={attemptId} record={record} question={question} offer={offer} batch={batch} onChange={onChange} />}
    </div>
  );
}

function SelfMark({ record, total, onChange }) {
  const { t } = useApp();
  const [busy, setBusy] = useState(false);
  const half = Math.round(total) / 2;
  const mark = async (marks) => {
    setBusy(true);
    try {
      onChange(await selfMark(record, marks));
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
      setBusy(false);
    }
  };
  return (
    <section className="stack stretch gap-xs">
      <h3 className="t-title-small">{t('selfMarkTitle')}</h3>
      <p className="t-body-small muted" style={{ paddingBlockEnd: 4 }}>{t(record.marking_status === 'pending_ai' ? 'selfMarkAiOffHint' : 'selfMarkHint')}</p>
      <Button loading={busy} onClick={() => mark(total)}>{t('selfMarkGotIt')}</Button>
      {half > 0 && half < total && <Button variant="outlined" disabled={busy} onClick={() => mark(half)}>{t('selfMarkPartial')}</Button>}
      <Button variant="outlined" disabled={busy} onClick={() => mark(0)}>{t('selfMarkMissed')}</Button>
    </section>
  );
}

const InProgress = () => {
  const { t } = useApp();
  return <Note icon="hourglass_top_rounded" title={t('aiGradeInProgress')} body={t('aiGradeInProgressHint')}><div className="bar moving"><span /></div></Note>;
};

/** AI marking is always the student's own choice, with its price shown first. */
const AUTO_REASONS = { INSUFFICIENT_CREDITS: 'errorInsufficientCredits', CONSENT_REQUIRED: 'aiAutoConsentRequired', CONSENT_RENEWAL_REQUIRED: 'aiAutoConsentRenewal', AI_DISABLED: 'aiDisabledNotice', AI_PRICE_NOT_CONFIGURED: 'aiPriceNotConfigured' };

/** `grade` marks one answer; a lesson's exercises pass their own, already agreed to in the session's settings. */
export function AiMark({ attemptId, record, question, offer, batch, onChange, grade = () => aiGrade(attemptId, record), agreed = false, auto = false }) {
  const { t, fmt } = useApp();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState(null);
  const [receipt, setReceipt] = useState(null);

  const begun = useRef(false);
  useEffect(() => {
    if (!auto || begun.current || record.marking_status !== 'pending_ai' || markingNow(record) || !offer?.enabled) return;
    begun.current = true;
    void request();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [auto]);

  if (busy || markingNow(record)) return <InProgress />;
  if (record.marking_status === 'marked') {
    if (!record.ai_feedback?.trim()) return null;
    return (
      <Note icon="auto_awesome_outlined" title={t('aiGradeUnofficial')} body={record.ai_feedback.trim()}>
        {!agreed && <p className="t-label-medium ink-info">{record.awarded_marks >= question.marks ? t('marksAwarded', { value: fmt.marks(record.awarded_marks) }) : t('partlyCorrect', { awarded: fmt.marks(record.awarded_marks ?? 0), total: fmt.marks(question.marks) })}</p>}
        {record.ai_missing_points?.length > 0 && <div><h4 className="t-label-large">{t('aiGradeMissingPoints')}</h4><ul className="bullets">{record.ai_missing_points.map((point, index) => <li key={index}><RichText className="t-body-small">{point}</RichText></li>)}</ul></div>}
        {record.ai_criterion_scores?.length > 0 && <Criteria scores={record.ai_criterion_scores} criteria={question.criteria ?? []} />}
        {receipt && <p className="t-label-small muted">{receipt}</p>}
      </Note>
    );
  }
  if (batch) return <Note icon="schedule_rounded" title={t('aiGradeTitle')} body={t('errorAiBatchMode')} />;
  if (!offer?.enabled) return <p className="t-body-small ink-warning">{t(offer?.reason === 'AI_PRICE_NOT_CONFIGURED' ? 'aiPriceNotConfigured' : 'aiDisabledNotice')}</p>;

  async function request() {
    setAsking(false);
    setBusy(true);
    setFailure(null);
    try {
      const result = await grade();
      setReceipt(result.charged > 0 ? t('aiGradeCharged', { credits: result.charged }) : result.recovered ? t('aiGradeRecovered') : null);
      if (result.record.marking_status === 'marked') playAnswer(Boolean(result.record.correct));
      onChange(result.record);
    } catch (error) {
      setFailure(toFailure(error));
    }
    // Even a lost reply may have used credits, so the balance is read again.
    void refreshWallet();
    setBusy(false);
  }
  const price = t('costsCredits', { credits: t('creditsCount', { count: offer.credits }) });
  return (
    <section className="stack stretch gap-xxs">
      {record.ai_auto?.status === 'failed' && <div style={{ paddingBlockEnd: 8 }}><Note icon="error_outline_filled" title={t('aiAutoFailedTitle')} body={t(AUTO_REASONS[record.ai_auto.error_code] ?? 'aiGradeFailed')}><p className="t-label-small muted">{t('aiAutoFailedBody')}</p></Note></div>}
      <Button variant="outlined" icon="auto_awesome_outlined" onClick={() => (agreed ? request() : setAsking(true))}>{t(agreed ? 'exerciseCheckNow' : 'aiGradeTitle')}</Button>
      <p className="t-body-small muted">{price} {t('aiGradeNoCharge')}</p>
      {failure && (
        <div role="alert">
          <p className="t-body-small error-text">{failure.isTimeout ? t('aiGradeTimeoutHint') : failureMessage(t, failure)}</p>
          {failure.code === 'INSUFFICIENT_CREDITS' && <Button variant="text" to="/packages">{t('addCredit')}</Button>}
        </div>
      )}
      {asking && (
        <Dialog title={t('aiGradeConfirmTitle')} onClose={() => setAsking(false)} actions={(
          <><Button variant="text" onClick={() => setAsking(false)} data-autofocus>{t('cancel')}</Button><Button wide={false} onClick={request}>{t('aiGradeTitle')}</Button></>
        )}>
          <p>{t('aiGradeAbout')}</p>
          <p className="t-title-small">{price}</p>
          <p className="t-body-small muted">{t('aiGradeNoCharge')}</p>
        </Dialog>
      )}
    </section>
  );
}

/** What each marking point earned. */
const Criteria = ({ scores, criteria }) => {
  const { t, fmt } = useApp();
  return (
    <div>
      <h4 className="t-label-large">{t('aiCriterionBreakdown')}</h4>
      <ul className="stack stretch gap-xxs">{scores.map((score, index) => {
        const criterion = criteria.find((item) => item?.id && item.id === score.criterion_id);
        const most = criterion?.marks ?? score.maximum_marks;
        return (
          <li key={score.criterion_id ?? index}>
            <p className="row" style={{ alignItems: 'flex-start' }}><RichText className="t-body-small grow">{criterionText(criterion) || score.text || t('aiCriterionLabel', { index: index + 1 })}</RichText><bdi className="t-label-small">{most == null ? fmt.marks(score.awarded_marks ?? 0) : t('aiCriterionMarks', { awarded: fmt.marks(score.awarded_marks ?? 0), maximum: fmt.marks(most) })}</bdi></p>
            {score.evidence?.trim() && <p dir="auto" className="t-body-small muted">{score.evidence}</p>}
          </li>
        );
      })}</ul>
    </div>
  );
};

/** A tick that draws itself, then one soft ring. */
export const CheckBloom = () => (
  <svg className="check-bloom" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden="true">
    <circle cx="12" cy="12" r="11" strokeWidth="1.4" /><path pathLength="1" d="M5.8 12.5 10.3 17 18.7 7.2" strokeWidth="2.9" strokeLinecap="round" strokeLinejoin="round" />
  </svg>
);

export const Note = ({ icon, title, body, children }) => (
  <section className="status-panel stack stretch gap-xs tone-info">
    <p className="row t-title-small" style={{ alignItems: 'flex-start' }}><Icon name={icon} size={20} /><span className="grow">{title}</span></p>
    <div className="stack stretch gap-sm on-panel">{body && <RichText className="t-body-medium roomy">{body}</RichText>}{children}</div>
  </section>
);
