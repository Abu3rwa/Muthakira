import { useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, ConfirmDialog, ErrorView, Loading, Page, Sheet, Switch, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { getAttempt, loadAttempt, setAiMarking, setModelAnswer } from './practice.js';

/**
 * The two choices of a practice: marking open answers by AI as they are sent,
 * which costs credits and so asks first, and showing the model answers.
 */
export function PracticeOptions({ attempt, offer, onChange }) {
  const { t } = useApp();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(null);
  async function run(name, work) {
    setBusy(name);
    try { await work(); } catch (error) { snack(failureMessage(t, toFailure(error))); }
    setBusy(null);
  }
  const mark = (on) => run('ai', async () => {
    setAsking(false);
    const { attempt: next, queued } = await setAiMarking(attempt.id, on);
    snack(on && queued > 0 ? t('aiMarkingQueued', { count: queued }) : t(on ? 'aiMarkingConsentOn' : 'aiMarkingConsentOff'));
    await onChange(next);
  });
  const note = !offer?.enabled ? t(offer?.reason === 'AI_PRICE_NOT_CONFIGURED' ? 'aiPriceNotConfigured' : 'aiDisabledNotice')
    : offer.credits == null ? t('aiGradeCostNote') : t('aiMarkingConsentBody', { credits: offer.credits });
  const automatic = Boolean(attempt.ai_marking_consent);
  return (
    <div className="stack stretch gap-xs">
      <Card><Switch checked={automatic} disabled={(!offer?.enabled && !automatic) || busy === 'ai' || attempt.ai_grading_mode === 'batch'} label={t('aiMarkingConsentTitle')} hint={note} onChange={(on) => (on ? setAsking(true) : mark(false))} /></Card>
      <Card><Switch checked={Boolean(attempt.show_model_answer)} disabled={busy === 'model'} label={t('modelAnswerToggleTitle')} hint={t('modelAnswerToggleHint')} onChange={(on) => run('model', async () => onChange((await setModelAnswer(attempt.id, on)).attempt))} /></Card>
      {asking && <ConfirmDialog title={t('aiMarkingConsentConfirmTitle')} body={t('aiMarkingConsentConfirmBody', { credits: offer.credits ?? 0 })} confirm={t('aiMarkingConsentTitle')} onConfirm={() => mark(true)} onClose={() => setAsking(false)} />}
    </div>
  );
}

export function OptionsSheet({ onClose, ...options }) {
  const { t } = useApp();
  return (
    <Sheet title={t('sessionOptionsTitle')} onClose={onClose}>
      <p className="t-body-small muted" style={{ marginBlock: '-12px 16px' }}>{t('sessionOptionsHint')}</p>
      <PracticeOptions {...options} />
      <div style={{ paddingBlockStart: 16 }}><Button variant="outlined" onClick={onClose}>{t('close')}</Button></div>
    </Sheet>
  );
}

/** What a student sees before the first question of a paper. */
export function StartScreen() {
  const { t, fmt } = useApp();
  const { attemptId } = useParams();
  const navigate = useNavigate();
  const { data, failure, reload, setData } = useLoad((signal) => loadAttempt(attemptId, { signal }), [attemptId]);
  const change = async (attempt) => {
    // The server's own word on the attempt, in case the answer left something out.
    const view = await getAttempt(attemptId).catch(() => null);
    setData((old) => ({ ...old, view: view ?? { ...old.view, attempt: { ...old.view.attempt, ...attempt } } }));
  };
  const paper = data?.paper;
  return (
    <Page title={paper?.subject ?? t('practiceTitle')} back="/practice">
      {failure ? <ErrorView failure={failure} onRetry={reload} /> : !data ? <Loading count={2} lines={3} /> : (
        <div className="stack stretch gap-md">
          <Card className="stack stretch gap-xs">
            <h2 className="t-title-small" style={{ paddingBlockEnd: 4 }}>{t('practiceSetupTitle')}</h2>
            <p className="t-body-small muted" style={{ lineHeight: 1.6 }}>{t('practiceSetupIntro')}</p>
            <p className="t-label-small muted">{[t('questionCount', { count: data.entries.length }), paper.total_marks > 0 && t('totalMarks', { count: fmt.marks(paper.total_marks) })].filter(Boolean).join(' · ')}</p>
          </Card>
          <PracticeOptions attempt={data.view.attempt} offer={data.view.ai_grading} onChange={change} />
          <div style={{ paddingBlockStart: 8 }}><Button icon="play_arrow_rounded" onClick={() => navigate(`/practice/session/${attemptId}`, { replace: true })}>{t('startPractice')}</Button></div>
        </div>
      )}
    </Page>
  );
}
