import { useState } from 'react';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Dialog, Icon, snack } from '../../ui/index.jsx';
import { RichText } from '../content/RichText.jsx';
import { keyLines } from '../exams/exams.js';
import { refreshWallet } from '../wallet/wallet.js';
import { creditOf } from './answers.js';
import { aiGrade, selfMark } from './practice.js';

const LOOKS = {
  pending: { tone: 'tone-info', icon: 'hourglass_bottom_rounded' },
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

/** Everything the server said about one answer, and whatever is still to do. */
export function Marking({ attemptId, record, question, language, offer, batch, onChange }) {
  const { t } = useApp();
  const label = useCreditLabel();
  const { tone, icon } = LOOKS[creditOf(record, question.marks)];
  const lines = keyLines(record.key, { ...question, language });
  const explanation = record.explanation?.trim();
  const model = record.model_answer?.trim();
  return (
    <div className="stack stretch gap-sm">
      <section className={`marking status-panel stack stretch gap-sm ${tone}`} role="status">
        <p className="row t-title-small" style={{ alignItems: 'flex-start' }}><Icon name={icon} size={20} /><span className="grow">{label(record, question.marks)}</span></p>
        {(explanation || lines.length > 0 || model) && (
          <div className="stack stretch gap-sm on-panel">
            {explanation && <Part title={t('explanation')}><RichText className="t-body-medium roomy">{explanation}</RichText></Part>}
            {lines.length > 0 && <Part title={t('answerKey')}>{lines.map((line, index) => <RichText key={index} className="reading">{line}</RichText>)}</Part>}
            {model && <Part title={t('modelAnswer')}><RichText className="reading">{model}</RichText></Part>}
          </div>
        )}
      </section>
      {record.marking_status === 'pending_self' && <SelfMark record={record} total={question.marks} onChange={onChange} />}
      {(record.marking_status === 'pending_ai' || record.marking_method === 'ai_rubric') && <AiMark attemptId={attemptId} record={record} offer={offer} batch={batch} onChange={onChange} />}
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
    <section className="card pad stack stretch gap-xs">
      <h3 className="t-title-small">{t('selfMarkTitle')}</h3>
      <p className="t-body-small muted" style={{ paddingBlockEnd: 4 }}>{t('selfMarkHint')}</p>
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
function AiMark({ attemptId, record, offer, batch, onChange }) {
  const { t } = useApp();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState(null);
  const [receipt, setReceipt] = useState(null);

  if (busy || record.ai_inflight) return <InProgress />;
  if (record.marking_status === 'marked') {
    if (!record.ai_feedback?.trim()) return null;
    return (
      <Note icon="auto_awesome_outlined" title={t('aiGradeUnofficial')} body={record.ai_feedback.trim()}>
        {record.ai_missing_points?.length > 0 && <div><h4 className="t-label-large">{t('aiGradeMissingPoints')}</h4><ul className="bullets">{record.ai_missing_points.map((point, index) => <li key={index}><RichText className="t-body-small">{point}</RichText></li>)}</ul></div>}
        {receipt && <p className="t-label-small muted">{receipt}</p>}
      </Note>
    );
  }
  if (batch) return <Note icon="auto_awesome_outlined" title={t('aiGradeTitle')} body={t('errorAiBatchMode')} />;
  if (!offer?.enabled) return <Note icon="auto_awesome_outlined" title={t('aiGradeTitle')} body={t('aiGradeUnavailable')} />;

  async function request() {
    setAsking(false);
    setBusy(true);
    setFailure(null);
    try {
      const result = await aiGrade(attemptId, record);
      setReceipt(result.charged > 0 ? t('aiGradeCharged', { credits: result.charged }) : result.recovered ? t('aiGradeRecovered') : null);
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
      <Button variant="outlined" icon="auto_awesome_outlined" onClick={() => setAsking(true)}>{t('aiGradeTitle')}</Button>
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

const Note = ({ icon, title, body, children }) => (
  <section className="status-panel stack stretch gap-xs tone-info">
    <p className="row t-title-small" style={{ alignItems: 'flex-start' }}><Icon name={icon} size={20} /><span className="grow">{title}</span></p>
    <div className="stack stretch gap-sm on-panel">{body && <RichText className="t-body-medium roomy">{body}</RichText>}{children}</div>
  </section>
);
