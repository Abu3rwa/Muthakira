import { useCallback, useEffect, useState } from 'react';
import { Navigate, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, Dialog, EmptyView, ErrorView, Icon, IconButton, Loading, Page, Sheet, TextField, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider, RichText, withoutFigures } from '../content/RichText.jsx';
import { resumeIndex } from '../exams/exams.js';
import { Path, QuestionText, StimulusBlock } from '../exams/QuestionText.jsx';
import { AnswerInput } from './AnswerInput.jsx';
import { Marking } from './Marking.jsx';
import { INSTRUCTIONS, answersInline, creditOf, hasAnswer, startingAnswer, tidyAnswer } from './answers.js';
import { closeAttempt, getAttempt, loadAttempt, loadDrafts, recordsOf, reportQuestion, saveDraft, sendWaiting, showMarking, submitAnswer, useSentRound, waitingAnswers } from './practice.js';

export function SessionScreen() {
  const { t } = useApp();
  const { attemptId } = useParams();
  const { data, failure, reload } = useLoad((signal) => loadAttempt(attemptId, { signal }), [attemptId]);
  if (data?.view.attempt.status === 'closed') return <Navigate to={`/practice/session/${attemptId}/result`} replace />;
  if (data?.entries.length) return <Session key={attemptId} attemptId={attemptId} {...data} />;
  return (
    <Page title={t('practiceTitle')} back="/practice">
      {failure ? <ErrorView failure={failure} onRetry={reload} /> : data ? <EmptyView title={t('emptyPractice')} message={t('emptyPracticeHint')} /> : <Loading count={2} lines={4} />}
    </Page>
  );
}

const waitingFor = (attemptId) => new Map(waitingAnswers().filter((item) => item.attemptId === attemptId).map((item) => [item.questionId, item.answer]));

function Session({ attemptId, view, paper, entries, language }) {
  const { t } = useApp();
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();
  const [records, setRecords] = useState(() => recordsOf(view));
  const [typed, setTyped] = useState(() => ({ ...loadDrafts(attemptId), ...Object.fromEntries(waitingFor(attemptId)) }));
  const [waiting, setWaiting] = useState(() => waitingFor(attemptId));
  const [again, setAgain] = useState(() => new Set());
  const [first] = useState(() => resumeIndex(entries, records));
  const [busy, setBusy] = useState(false);
  const [open, setOpen] = useState(null);
  const sentRound = useSentRound();

  const asked = Number(params.get('question') ?? NaN);
  const index = Number.isInteger(asked) ? Math.min(Math.max(asked, 0), entries.length - 1) : first;
  const go = (next) => setParams({ question: next }, { replace: true });
  const entry = entries[index];
  const { question } = entry;
  const saved = records.get(question.id);
  const record = again.has(question.id) ? null : saved;
  const answer = record ? record.answer : typed[question.id] ?? startingAnswer(question, language);
  const ready = hasAnswer(answer);
  const last = index === entries.length - 1;

  const setRecord = (next) => setRecords((old) => new Map(old).set(next.question_id, next));
  const refresh = useCallback(async () => {
    const next = recordsOf(await getAttempt(attemptId));
    setWaiting(waitingFor(attemptId));
    // The key arrives once, with the answer, so it is carried over.
    setRecords((old) => new Map([...next].map(([id, fresh]) => {
      const before = old.get(id);
      return [id, before?.answered_at === fresh.answered_at ? { ...before, ...fresh, key: fresh.key ?? before.key, explanation: fresh.explanation ?? before.explanation, model_answer: fresh.model_answer ?? before.model_answer } : fresh];
    })));
  }, [attemptId]);
  useEffect(() => { if (sentRound) refresh().catch(() => {}); }, [sentRound, refresh]);
  const inFlight = [...records.values()].some((item) => item.ai_inflight);
  useEffect(() => {
    if (!inFlight) return undefined;
    const timer = setInterval(() => refresh().catch(() => {}), 5000);
    return () => clearInterval(timer);
  }, [inFlight, refresh]);

  const change = (value) => {
    setTyped((old) => ({ ...old, [question.id]: value }));
    saveDraft(attemptId, question.id, value);
  };
  const leave = (setter) => setter((old) => { const next = new (old.constructor)(old); next.delete(question.id); return next; });

  async function check() {
    setBusy(true);
    try {
      setRecord(await submitAnswer(attemptId, question.id, tidyAnswer(answer)));
      showMarking();
      leave(setAgain);
      leave(setWaiting);
      setTyped(({ [question.id]: _, ...rest }) => rest);
    } catch (error) {
      const failure = toFailure(error);
      if (failure.isOffline) setWaiting(waitingFor(attemptId));
      snack(failure.isOffline ? t('offlineQueued') : failureMessage(t, failure));
    }
    setBusy(false);
  }
  function tryAgain() {
    if (record.marking_method === 'ai_rubric' && record.marking_status === 'marked') snack(t('tryAgainAiWarning'));
    setTyped((old) => ({ ...old, [question.id]: record.answer }));
    setAgain((old) => new Set(old).add(question.id));
  }
  /** Waiting answers go first: a finished practice takes no more. */
  async function askFinish() {
    setOpen(null);
    setBusy(true);
    await sendWaiting();
    setWaiting(waitingFor(attemptId));
    setBusy(false);
    setOpen('finish');
  }
  async function finish() {
    setBusy(true);
    try {
      await closeAttempt(attemptId);
      navigate(`/practice/session/${attemptId}/result`, { replace: true });
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
      setOpen(null);
      setBusy(false);
    }
  }
  const state = record ? null : waiting.has(question.id) ? 'waiting' : question.id in typed && ready ? 'draft' : null;
  const mayRetry = record && !record.ai_inflight && creditOf(record, question.marks) !== 'full';
  return (
    <Page title={paper.subject ?? t('practiceTitle')} back="/practice" actions={(
      <><IconButton icon="grid_view_rounded" label={t('questionNavigator')} onClick={() => setOpen('map')} /><IconButton icon="report_gmailerrorred_rounded" label={t('reportQuestion')} onClick={() => setOpen('report')} /></>
    )}>
      <FiguresProvider figures={paper.figures}>
        <div className="stack stretch gap-md">
          <div className="stack stretch gap-xxs">
            <p className="row"><span className="t-label-large grow">{t('questionOf', { current: index + 1, total: entries.length })}</span><span className="t-label-small muted">{t('answeredCount', { count: records.size })}</span></p>
            <div className="bar" aria-hidden="true"><span style={{ width: `${(records.size / entries.length) * 100}%` }} /></div>
          </div>
          <QuestionCard key={question.id} entry={entry} answered={Boolean(record)}>
            <AnswerInput key={question.id} question={question} language={language} value={answer} onChange={change} disabled={Boolean(record) || busy} revealedKey={record?.key} />
          </QuestionCard>
          <p className={`answer-state row t-body-small ${state === 'waiting' ? 'ink-warning' : 'ink-info'}`} role="status">{state && <><Icon name={state === 'waiting' ? 'cloud_off_rounded' : 'edit_note_rounded'} size={18} />{t(state === 'waiting' ? 'waitingToSend' : 'savedOnDevice')}</>}</p>
          {record && <Marking key={`${question.id}.${record.answered_at}`} attemptId={attemptId} record={record} question={question} language={language} offer={view.ai_grading} batch={view.attempt.ai_grading_mode === 'batch'} onChange={setRecord} />}
          {mayRetry && <div><Button variant="text" icon="refresh_rounded" iconSize={18} onClick={tryAgain}>{t('tryAgain')}</Button></div>}
          {last && <Button variant="outlined" onClick={askFinish}>{t('finishPractice')}</Button>}
        </div>
      </FiguresProvider>
      <div className="bottom-action stack stretch gap-xs">
        {!record && (
          <>
            <Button loading={busy} disabled={!ready} onClick={check}>{t('checkAnswer')}</Button>
            {!ready && <p className="t-body-small muted center">{t('checkDisabledHint')}</p>}
          </>
        )}
        <div className="row" style={{ gap: 'var(--space-sm)' }}>
          <IconButton icon="arrow_back_rounded" label={t('previousQuestion')} tonal disabled={index === 0} onClick={() => go(index - 1)} />
          <Button variant="outlined" className="grow" disabled={last} onClick={() => go(index + 1)}><span className="row">{t('nextQuestion')}<Icon name="arrow_forward_rounded" size={20} /></span></Button>
        </div>
      </div>
      {open === 'map' && <QuestionMap entries={entries} records={records} waiting={waiting} current={index} onSelect={(next) => { setOpen(null); go(next); }} onFinish={askFinish} onClose={() => setOpen(null)} />}
      {open === 'report' && <ReportDialog question={question} onClose={() => setOpen(null)} />}
      {open === 'finish' && (
        <Dialog title={t('finishConfirmTitle')} onClose={busy ? undefined : () => setOpen(null)} actions={(
          <><Button variant="text" disabled={busy} onClick={() => setOpen(null)} data-autofocus>{t('backToQuestions')}</Button><Button wide={false} loading={busy} onClick={finish}>{t('finishPractice')}</Button></>
        )}>
          <p>{t('finishConfirmBody')}</p>
          <p className="t-label-medium">{t('answeredCount', { count: records.size })} · {t('questionCount', { count: entries.length })}</p>
          {waiting.size > 0 && <p className="t-label-medium ink-warning">{t('pendingUploadCount', { count: waiting.size })}</p>}
        </Dialog>
      )}
    </Page>
  );
}

/** The passage, the headings, the question and its answer. */
/** "Worth 2 marks", counted properly for whole marks. */
const worth = (t, fmt, marks) => (Number.isInteger(Number(marks)) ? t('marksWorth', { value: Number(marks) }) : t('marksWorthDecimal', { value: fmt.marks(marks) }));

export function QuestionCard({ entry: { question, sections, stimulus }, answered, note, children }) {
  const { t, fmt } = useApp();
  const inline = answersInline(question);
  const given = answered && <p className="t-label-small muted">{t('yourAnswer')}</p>;
  return (
    <>
      {stimulus && <Card className="stack stretch gap-sm"><h2 className="t-title-medium">{t('stimulusTitle')}</h2><StimulusBlock stimulus={stimulus} /></Card>}
      <Card className="stack stretch gap-xs">
        <p className="row"><Path>{question.path}</Path><span className="t-label-small muted">{[worth(t, fmt, question.marks), note].filter(Boolean).join(' · ')}</span></p>
        {sections.map((section) => section.text && <RichText key={section.id} className="t-title-small">{section.text}</RichText>)}
        {!inline && <QuestionText question={question} withTable={false} />}
        {INSTRUCTIONS[question.type] && <p className="t-body-small muted">{t(INSTRUCTIONS[question.type])}</p>}
        {inline && <>{given}{children}</>}
      </Card>
      {!inline && <Card className="stack stretch gap-xs">{given}{children}</Card>}
    </>
  );
}

function QuestionMap({ entries, records, waiting, current, onSelect, onFinish, onClose }) {
  const { t, fmt } = useApp();
  const groups = [];
  entries.forEach((entry, index) => {
    const section = entry.sections.at(-1) ?? null;
    if (!groups.length || groups.at(-1).section?.id !== section?.id) groups.push({ section, items: [] });
    groups.at(-1).items.push({ entry, index });
  });
  const stateOf = (id) => {
    const record = records.get(id);
    if (waiting.has(id)) return { tone: 'tone-warning', label: t('waitingToSend') };
    if (!record) return { tone: '', label: t('unansweredLabel') };
    return record.marking_status === 'marked' ? { tone: 'done', label: t('answeredLabel') } : { tone: 'tone-info', label: t('pendingLabel') };
  };
  return (
    <Sheet title={t('questionNavigator')} onClose={onClose}>
      <div className="stack stretch gap-md">
        <p className="row wrap t-label-small muted" style={{ gap: 'var(--space-xxs) var(--space-sm)' }}>{[['current', 'currentLabel'], ['done', 'answeredLabel'], ['tone-info', 'pendingLabel'], ['', 'unansweredLabel']].map(([tone, label]) => <span key={label} className="row" style={{ gap: 6 }}><span className={`map-key ${tone}`} />{t(label)}</span>)}</p>
        {groups.map(({ section, items }) => (
          <div key={items[0].index} className="stack stretch gap-xxs">
            {section?.text && <p dir="auto" className="t-title-small two-lines">{withoutFigures(section.text)}</p>}
            <div className="row wrap">{items.map(({ entry, index }) => {
              const { tone, label } = stateOf(entry.question.id);
              return <button key={index} type="button" className={`map-item t-label-large ${index === current ? 'current' : tone}`} aria-current={index === current || undefined} aria-label={`${t('questionLabel', { path: index + 1 })}, ${label}`} data-autofocus={index === current || undefined} onClick={() => onSelect(index)}>{fmt.integer(index + 1)}</button>;
            })}</div>
          </div>
        ))}
        <Button icon="flag_outlined" onClick={onFinish}>{t('finishPractice')}</Button>
      </div>
    </Sheet>
  );
}

const REASONS = [['wrong_key', 'reportReason2'], ['typo', 'reportReason3'], ['unclear', 'reportReason1'], ['other', 'reportReason4']];

export function ReportDialog({ question, onClose }) {
  const { t } = useApp();
  const [code, setCode] = useState('wrong_key');
  const [text, setText] = useState('');
  const [error, setError] = useState(null);
  const [busy, setBusy] = useState(false);
  async function send() {
    const words = text.trim();
    if (words && words.length < 5) { setError(t('reportReasonHint')); return; }
    setBusy(true);
    try {
      await reportQuestion(question.id, { code, reason: words || t(REASONS.find(([value]) => value === code)[1]) });
      snack(t('reportSent'));
      onClose();
    } catch (failure) {
      snack(failureMessage(t, toFailure(failure)));
      setBusy(false);
    }
  }
  return (
    <Dialog title={t('reportQuestion')} onClose={busy ? undefined : onClose} actions={(
      <><Button variant="text" disabled={busy} onClick={onClose}>{t('cancel')}</Button><Button wide={false} loading={busy} onClick={send}>{t('reportQuestion')}</Button></>
    )}>
      <div role="radiogroup" aria-label={t('reportReasonLabel')}>{REASONS.map(([value, label]) => (
        <label key={value} className="radio"><input type="radio" name="reason" checked={code === value} onChange={() => setCode(value)} /><span>{t(label)}</span></label>
      ))}</div>
      <TextField label={t('reportTextHint')} value={text} onChange={(value) => { setText(value); setError(null); }} error={error} multiline rows={3} maxLength={500} />
    </Dialog>
  );
}
