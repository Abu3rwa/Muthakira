import { useState } from 'react';
import { Navigate, useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { playAnswer, playSound } from '../../core/sound.js';
import { Button, EmptyView, ErrorView, Icon, IconButton, Loading, Page, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider } from '../content/RichText.jsx';
import { Path, QuestionText, StimulusBlock } from '../exams/QuestionText.jsx';
import { AnswerInput } from './AnswerInput.jsx';
import { Marking } from './Marking.jsx';
import { ReportDialog, worth } from './SessionScreen.jsx';
import { INSTRUCTIONS, answersInline, hasAnswer, startingAnswer, tidyAnswer } from './answers.js';
import { closeAttempt, loadAttempt, nextQuestion, showMarking, submitAnswer } from './practice.js';

/** One question at a time, chosen and matched in difficulty by the server. */
export function AdaptiveSessionScreen() {
  const { t } = useApp();
  const { attemptId } = useParams();
  const { data, failure, reload } = useLoad(async (signal) => {
    const attempt = await loadAttempt(attemptId, { signal });
    return { ...attempt, step: attempt.view.attempt.status === 'closed' ? null : await nextQuestion(attemptId, { signal }) };
  }, [attemptId]);
  if (data && !data.step) return <Navigate to={`/practice/session/${attemptId}/result`} replace />;
  if (data) return <AdaptiveSession key={attemptId} attemptId={attemptId} {...data} />;
  return <Page title={t('adaptivePractice')} back="/practice/adaptive">{failure ? <ErrorView failure={failure} onRetry={reload} /> : <Loading count={2} lines={4} />}</Page>;
}

function AdaptiveSession({ attemptId, view, paper, entries, language, step: firstStep }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const [step, setStep] = useState(firstStep);
  const [answered, setAnswered] = useState(view.answers.length);
  const [typed, setTyped] = useState(undefined);
  const [record, setRecord] = useState(null);
  const [busy, setBusy] = useState(false);
  const [reporting, setReporting] = useState(false);

  // The paper knows the headings and the borrowed choices; the step may not.
  const entry = step.question && (entries.find(({ question }) => question.id === step.question.id) ?? { question: step.question, sections: [], stimulus: step.question.stimulus });
  const question = entry?.question;
  const answer = record ? record.answer : typed ?? (question && startingAnswer(question, language));

  async function run(work) {
    setBusy(true);
    try { await work(); } catch (error) {
      const failure = toFailure(error);
      snack(failure.isOffline && work === check ? t('offlineQueued') : failureMessage(t, failure));
    }
    setBusy(false);
  }
  const check = async () => {
    const sent = await submitAnswer(attemptId, question.id, tidyAnswer(answer), { adaptive: true });
    playAnswer(sent.marking_status === 'marked' ? Boolean(sent.correct) : null);
    setRecord(sent);
    showMarking();
    setAnswered((count) => count + 1);
  };
  const next = async () => {
    setStep(await nextQuestion(attemptId));
    setRecord(null);
    setTyped(undefined);
    window.scrollTo(0, 0);
  };
  const finish = async () => {
    await closeAttempt(attemptId);
    if (answered) playSound('complete');
    navigate(`/practice/session/${attemptId}/result`, { replace: true });
  };
  return (
    <Page title={paper.subject ?? t('adaptivePractice')} back="/practice/adaptive" actions={question && <IconButton icon="report_gmailerrorred_rounded" label={t('reportQuestion')} onClick={() => setReporting(true)} />}>
      {question ? (
        <FiguresProvider figures={[...(paper.figures ?? []), ...(step.figures ?? [])]}>
          <div className="stack stretch gap-md">
            <p className="row"><span className="t-label-large grow">{t('answeredCount', { count: answered })}</span><span className="t-label-small muted">{t('adaptiveRemaining', { count: step.remaining_count })}</span></p>
            {entry.stimulus && <StimulusBlock stimulus={entry.stimulus} />}
            <div className="stack stretch gap-xs">
              <p className="row"><Path>{question.path}</Path><span className="t-label-small muted">{worth(t, fmt, question.marks)} · {t('adaptiveAutoLevel')}</span></p>
              {!answersInline(question) && <QuestionText question={question} withTable={false} />}
              {INSTRUCTIONS[question.type] && <p className="t-body-small muted">{t(INSTRUCTIONS[question.type])}</p>}
            </div>
            <AnswerInput key={question.id} question={question} language={language} value={answer} onChange={setTyped} disabled={Boolean(record) || busy} revealedKey={record?.key} />
            {record && <Marking key={question.id} attemptId={attemptId} record={record} question={question} language={language} offer={view.ai_grading} batch={view.attempt.ai_grading_mode === 'batch'} onChange={setRecord} />}
          </div>
        </FiguresProvider>
      ) : (
        <EmptyView title={t('adaptiveNoQuestions')} message={t(step.reason_code === 'no_access' ? 'adaptiveNoAccess' : 'adaptiveExhausted')} icon={step.reason_code === 'no_access' ? 'lock_outline_rounded' : 'task_alt_rounded'}>
          <Button wide={false} variant="text" to={step.reason_code === 'no_access' ? `/exams/${view.attempt.exam_id}` : '/exams'}>{t('browseExams')}</Button>
        </EmptyView>
      )}
      <div className="bottom-action stack stretch">
        {question && (record
          ? <Button loading={busy} onClick={() => run(next)}><span className="row">{t('nextQuestion')}<Icon name="arrow_forward_rounded" size={20} /></span></Button>
          : <Button loading={busy} disabled={!hasAnswer(answer)} onClick={() => run(check)}>{t('checkAnswer')}</Button>)}
        <Button variant="text" className="wide" disabled={busy} onClick={() => run(finish)}>{t('finishPractice')}</Button>
      </div>
      {reporting && <ReportDialog question={question} onClose={() => setReporting(false)} />}
    </Page>
  );
}
