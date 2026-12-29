import { useEffect, useRef, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { playAnswer, playSound } from '../../core/sound.js';
import { Button, Card, ContentText, Dialog, EmptyView, ErrorView, Icon, Page, Sheet, Spinner, Switch, TextField, snack, useBack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider, RichText } from '../content/RichText.jsx';
import { keyLines } from '../exams/exams.js';
import { AnswerInput } from '../practice/AnswerInput.jsx';
import { AiMark, Verdict } from '../practice/Marking.jsx';
import { CountUp, Sparkles } from '../practice/ResultScreen.jsx';
import { worth } from '../practice/SessionScreen.jsx';
import { hasAnswer, tidyAnswer } from '../practice/answers.js';
import { showMarking } from '../practice/practice.js';
import { lessonsOf, useBook } from '../subjects/library.js';
import { refreshWallet } from '../wallet/wallet.js';
import { MAX_ANSWER, answersOf, checkAnswer, closeSession, isMarked, isObjective, languageOf, loadTyped, markTogether, openAnswers, reopenAnswer, reportGrade, revealModel, saveTyped, sendAnswer, setChecking, startSession, withAnswer } from './exercises.js';

/** The lesson's name and pictures, from the book on this device. */
export function useLesson() {
  const { id, lessonId } = useParams();
  const { book } = useBook(id);
  return { id, lessonId, book, lesson: book && lessonsOf(book).find((item) => item.id === lessonId), home: `/subjects/${id}/lessons/${lessonId}` };
}

export function ExerciseSessionScreen() {
  const { t } = useApp();
  const { lessonId, lesson, book, home } = useLesson();
  const { data, failure, reload } = useLoad((signal) => startSession(lessonId, { signal }), [lessonId]);
  const goBack = useBack(home);
  const none = failure?.code === 'LESSON_HAS_NO_EXERCISES' || (data && !data.exercises.length);
  return (
    <Page title={lesson?.title ?? t('lessonPracticeTitle')} back={home}>
      {none ? <EmptyView title={t('exerciseEmpty')} icon="edit_note_rounded"><Button wide={false} onClick={goBack}>{t('exerciseBackToLesson')}</Button></EmptyView>
        : failure ? <ErrorView failure={failure} onRetry={reload} />
          : data ? <FiguresProvider figures={book?.figures}><Session key={data.attempt.id} first={data} home={home} goBack={goBack} onRestart={reload} /></FiguresProvider>
            : <div className="wait"><Spinner large label={t('loading')} /></div>}
    </Page>
  );
}

function Session({ first, home, goBack, onRestart }) {
  const { t } = useApp();
  const navigate = useNavigate();
  const [view, setView] = useState(first);
  const { attempt, exercises } = view;
  const answers = answersOf(view);
  const [index, setIndex] = useState(() => { const next = exercises.findIndex((exercise) => !answers.has(exercise.id)); return next < 0 ? exercises.length - 1 : next; });
  const [typed, setTyped] = useState(() => loadTyped(attempt.id));
  const [busy, setBusy] = useState(null);
  const [open, setOpen] = useState(null);
  const [finished, setFinished] = useState(false);
  const [noModel, setNoModel] = useState([]);
  const [fresh, setFresh] = useState(null);
  const here = useRef(true);
  useEffect(() => { here.current = true; return () => { here.current = false; }; }, []);

  const batch = attempt.ai_grading_mode === 'batch';
  const checking = Boolean(attempt.ai_marking_consent);
  const offer = (batch ? view.ai_grading_batch : view.ai_grading) ?? { enabled: false };
  const exercise = exercises[index];
  const answer = answers.get(exercise.id);
  const language = languageOf(exercise);
  const last = index === exercises.length - 1;

  const type = (value) => setTyped((old) => { const next = { ...old, [exercise.id]: value }; saveTyped(attempt.id, next); return next; });
  /** One step at a time; a refusal is said in words and changes nothing. */
  async function run(name, work, onRefused) {
    setBusy(name);
    try { await work(); } catch (error) {
      const failure = toFailure(error);
      if (here.current) (onRefused ?? ((reason) => snack(failureMessage(t, reason))))(failure);
    }
    if (here.current) setBusy(null);
  }
  const send = () => run('send', async () => {
    if (!hasAnswer(typed[exercise.id])) { snack(t('fieldAnswerRequired')); return; }
    const result = await sendAnswer(attempt.id, exercise.id, tidyAnswer(typed[exercise.id]));
    setView((old) => withAnswer(old, result.answer, result.attempt));
    setFresh(result.answer.id);
    setTyped((old) => { const { [exercise.id]: _, ...rest } = old; saveTyped(attempt.id, rest); return rest; });
    playAnswer(isMarked(result.answer) ? Boolean(result.answer.correct) : null);
    showMarking();
  });
  const again = () => run('again', async () => {
    const result = await reopenAnswer(answer.id);
    setView((old) => withAnswer(old, result.answer));
    setFresh(null);
  });
  const reveal = () => run('reveal', async () => {
    const { model_answer: model } = await revealModel(answer.id);
    setView((old) => withAnswer(old, { ...answersOf(old).get(exercise.id), model_answer_revealed: true, model_answer: model }));
  }, (failure) => {
    if (failure.code === 'MODEL_ANSWER_UNAVAILABLE') setNoModel((old) => [...old, answer.id]);
    snack(t(failure.code === 'MODEL_ANSWER_UNAVAILABLE' ? 'exerciseNoModelAnswer' : 'exerciseRevealFailed'));
  });
  const choose = (on) => run('settings', async () => {
    setOpen(null);
    const next = await setChecking(attempt.id, on);
    setView((old) => ({ ...old, attempt: next }));
  });
  const finish = () => run('finish', async () => {
    const closed = await closeSession(attempt.id);
    playSound('complete');
    saveTyped(attempt.id, {});
    setView((old) => ({ ...old, attempt: closed }));
    if (!batch) { setFinished(true); return; }
    if (checking && openAnswers(view).some((item) => !isMarked(item))) {
      await markTogether(attempt.id).catch((error) => snack(failureMessage(t, toFailure(error))));
      void refreshWallet();
    }
    if (here.current) navigate(`${home}/exercises/result/${attempt.id}`, { replace: true });
  });
  const turn = (step) => { setIndex(index + step); window.scrollTo(0, 0); };

  if (finished) return <Summary view={view} onBack={goBack} onRestart={onRestart} />;
  // A reopened answer is written again; its old mark stays until the new one is sent.
  const writing = !answer || answer.retry_open;
  return (
    <>
      <div className="stack stretch gap-md">
        <div>
          <p className="row"><span className="t-title-medium grow">{t('exerciseProgress', { current: index + 1, total: exercises.length })}</span><span className="soft-pill t-label-medium">{t('answeredCount', { count: answers.size })}</span></p>
          {exercises.some((item) => !isObjective(item)) && <Button variant="text" className={checking ? '' : 'quiet'} icon="auto_awesome_outlined" iconSize={18} onClick={() => setOpen('settings')}>{t('exerciseAiSettings')}: {t(checking ? 'exerciseAiOn' : 'exerciseAiOff')}</Button>}
        </div>
        <ExerciseCard exercise={exercise} />
        {writing ? (
          <div className="stack stretch">
            <AnswerInput key={exercise.id} question={exercise} language={language} value={typed[exercise.id]} onChange={type} disabled={busy === 'send'} maxLength={MAX_ANSWER} />
            <div style={{ paddingBlock: 'var(--space-md) var(--space-xxs)' }}><Button icon="check_rounded" loading={busy === 'send'} onClick={send}>{t(checking && !batch && !isObjective(exercise) ? 'exerciseSubmitAndCheck' : 'exerciseSubmit')}</Button></div>
            <p className="t-body-small muted">{t(!answer ? 'exerciseLockedNote' : batch ? 'exerciseBatchRetryNote' : 'exerciseRetryNote')}</p>
          </div>
        ) : (
          <Answered
            key={`${answer.id}.${answer.attempts_count}`} exercise={exercise} answer={answer} language={language} attempt={attempt} offer={offer} batch={batch} checking={checking} fresh={fresh === answer.id} busy={busy}
            onMarked={(next, now) => setView((old) => withAnswer(old, next, now))} onReveal={noModel.includes(answer.id) ? null : reveal} onRetry={again} onReport={() => setOpen('report')}
          />
        )}
      </div>
      <div className="bottom-action stack stretch gap-xs">
        <div className="lesson-nav">
          <Button variant="outlined" icon="arrow_back_rounded" iconSize={18} disabled={index === 0} onClick={() => turn(-1)}>{t('previousQuestion')}</Button>
          <Button variant="outlined" icon="arrow_forward_rounded" iconSize={18} className="icon-last" disabled={last} onClick={() => turn(1)}>{t('nextQuestion')}</Button>
        </div>
        {answers.size >= exercises.length && <Button icon="flag_rounded" loading={busy === 'finish'} onClick={finish}>{t('exerciseFinish')}</Button>}
      </div>
      {open === 'settings' && <Settings batch={batch} offer={offer} checking={checking} busy={busy === 'settings'} onChange={choose} onClose={() => setOpen(null)} />}
      {open === 'report' && <GradeReport answerId={answer.id} onClose={() => setOpen(null)} />}
    </>
  );
}

const TYPES = { mcq: 'exerciseTypeMcq', true_false: 'exerciseTypeTrueFalse', fill_blank: 'exerciseTypeFillBlank', essay: 'exerciseTypeEssay' };

function ExerciseCard({ exercise }) {
  const { t, fmt } = useApp();
  return (
    <Card>
      <p className="row wrap" style={{ gap: 'var(--space-xxs) var(--space-xs)' }}>
        <span className="soft-pill t-label-small">{t(TYPES[exercise.type] ?? 'exerciseTypeShort')}</span>
        <span className="soft-pill t-label-small">{worth(t, fmt, exercise.marks)}</span>
      </p>
      {exercise.stimulus_text?.trim() && <RichText className="stimulus-box t-body-medium">{exercise.stimulus_text.trim()}</RichText>}
      {/* A blank is filled where it stands, so its sentence is shown once, with the answer. */}
      {exercise.type !== 'fill_blank' && <RichText className="t-title-medium exercise-words">{exercise.text}</RichText>}
    </Card>
  );
}

function Answered({ exercise, answer, language, attempt, offer, batch, checking, fresh, busy, onMarked, onReveal, onRetry, onReport }) {
  const { t } = useApp();
  const objective = isObjective(exercise);
  const marked = isMarked(answer);
  const waits = answer.marking_status === 'pending_ai';
  const lines = typeof answer.answer === 'boolean' ? [t(answer.answer ? 'trueLabel' : 'falseLabel')] : keyLines(answer.answer, { ...exercise, language });
  const shown = typeof answer.key === 'boolean' ? { ...answer, key: t(answer.key ? 'trueLabel' : 'falseLabel') } : answer;
  const grade = async () => {
    const result = await checkAnswer(attempt, answer.id);
    onMarked(result.answer, result.attempt);
    return { record: result.answer, charged: result.credits_charged ?? 0, recovered: Boolean(result.replayed) };
  };
  return (
    <div className="stack stretch gap-sm">
      <div>
        <h3 className="t-label-large" style={{ paddingBlockEnd: 'var(--space-xxs)' }}>{t('exerciseYourAnswer')}</h3>
        <Card pad={false} className="own-answer">{exercise.type === 'fill_blank' && <RichText className="t-body-medium muted">{exercise.text}</RichText>}{lines.map((line, index) => <RichText key={index} className="t-body-medium">{line}</RichText>)}</Card>
      </div>
      <Verdict record={shown} question={exercise} language={language} />
      {batch && !objective && !marked && <p className="queued-note t-body-small"><Icon name="schedule_rounded" size={20} /><span>{t('batchQueuedLesson')}</span></p>}
      {!batch && (marked || (waits && checking)) && (!objective || waits) && <AiMark attemptId={attempt.id} record={answer} question={exercise} offer={offer} batch={false} grade={grade} agreed auto={fresh && checking} onChange={() => {}} />}
      {batch && marked && answer.ai_feedback && <AiMark attemptId={attempt.id} record={answer} question={exercise} offer={offer} agreed onChange={() => {}} />}
      {marked && !objective && !answer.model_answer && onReveal && <Button variant="outlined" icon="visibility_outlined" loading={busy === 'reveal'} onClick={onReveal}>{t('exerciseShowModelAnswer')}</Button>}
      {marked && <Button variant="outlined" icon="replay_rounded" loading={busy === 'again'} onClick={onRetry}>{t('exerciseRetry')}</Button>}
      {marked && answer.marking_method === 'ai_rubric' && <div><Button variant="text" icon="flag_outlined" iconSize={18} onClick={onReport}>{t('exerciseReportGrade')}</Button></div>}
    </div>
  );
}

/** One choice for the whole session: whether open answers are checked, and what that costs. */
function Settings({ batch, offer, checking, busy, onChange, onClose }) {
  const { t, fmt } = useApp();
  const amount = offer.credits == null ? null : fmt.integer(offer.credits);
  const price = amount && t('aiQuoteCredits', { credits: amount });
  const hint = !offer.enabled ? t('aiDisabledNotice')
    : checking ? [t(batch ? 'exerciseAiBatchSwitchOn' : 'exerciseAiSwitchOn'), price].filter(Boolean).join('\n')
      : !batch ? [t('exerciseAiSwitchSubtitle'), price].filter(Boolean).join('\n')
        : amount ? t('aiBatchMarkingConsentBody', { count: offer.credits, amount }) : t('aiBatchGradeCostNote');
  return (
    <Sheet title={t('exerciseAiSettings')} onClose={onClose}>
      <p className="t-body-small muted" style={{ marginBlock: '-12px 12px', lineHeight: 1.5 }}>{t(batch ? 'exerciseAiBatchSettingsHint' : 'exerciseAiSettingsHint')}</p>
      <div className="pre-line"><Switch checked={checking} disabled={(!offer.enabled && !checking) || busy} label={t('exerciseAiSwitchTitle')} hint={hint} onChange={onChange} /></div>
    </Sheet>
  );
}

export function GradeReport({ answerId, onClose }) {
  const { t } = useApp();
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  async function send() {
    setBusy(true);
    try {
      await reportGrade(answerId, text.trim());
      snack(t('exerciseReportSent'));
      onClose();
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
      setBusy(false);
    }
  }
  return (
    <Dialog title={t('exerciseReportGrade')} onClose={busy ? undefined : onClose} actions={(
      <><Button variant="text" disabled={busy} onClick={onClose}>{t('cancel')}</Button><Button wide={false} loading={busy} disabled={text.trim().length < 5} onClick={send}>{t('confirm')}</Button></>
    )}>
      <p style={{ paddingBlockEnd: 'var(--space-xs)' }}>{t('exerciseReportHint')}</p>
      <TextField label={t('exerciseReportGrade')} value={text} onChange={setText} multiline rows={3} maxLength={500} data-autofocus />
    </Dialog>
  );
}

/** The end of a session whose answers were checked one by one. */
function Summary({ view, onBack, onRestart }) {
  const { t, fmt } = useApp();
  const total = view.attempt.total_marks ?? 0;
  const awarded = view.answers.reduce((sum, answer) => sum + (answer.awarded_marks ?? 0), 0);
  const waiting = view.answers.filter((answer) => !isMarked(answer)).length;
  return (
    <div className="stack stretch gap-sm">
      <section className="card primary score-panel stack stretch gap-xs center">
        <p className="t-label-large">{t(waiting ? 'provisionalScore' : 'finalScore')}</p>
        <div className="score"><p className="t-display-small"><CountUp value={waiting ? null : awarded} render={(value) => t('scoreOf', { awarded: fmt.marks(value ?? awarded), total: fmt.marks(total) })} /></p>{!waiting && <Sparkles />}</div>
        <div className="bar thick" aria-hidden="true"><span style={{ width: `${total > 0 ? Math.min(100, (awarded / total) * 100) : 0}%` }} /></div>
        {waiting > 0 && <p className="t-body-small" style={{ textAlign: 'start' }}>{t('exercisePendingNote')}</p>}
      </section>
      <div>
        <ContentText as="h2" className="t-title-medium">{t('exerciseSummaryTitle')}</ContentText>
        <p className="t-body-medium muted">{t('answeredCount', { count: view.answers.length })}</p>
        <p className={`t-body-medium ${waiting ? 'ink-warning' : 'muted'}`}>{waiting ? t('exercisePending', { count: waiting }) : t('exerciseAllDone')}</p>
      </div>
      <div className="stack stretch gap-xs">
        <Button onClick={onBack}>{t('exerciseBackToLesson')}</Button>
        <Button variant="outlined" icon="replay_rounded" onClick={onRestart}>{t('exerciseNewSession')}</Button>
      </div>
    </div>
  );
}
