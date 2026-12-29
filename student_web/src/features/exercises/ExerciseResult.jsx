import { useCallback, useEffect, useRef, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, ErrorView, IconButton, Page, Spinner, snack, useBack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider } from '../content/RichText.jsx';
import { refreshWallet } from '../wallet/wallet.js';
import { GradeReport, useLesson } from './ExerciseSession.jsx';
import { ResultReview } from './ResultReview.jsx';
import { answersOf, getSession, isBlank, isMarked, isObjective, markTogether, openAnswers, reviewItems, settled } from './exercises.js';

const EVERY = 3000;

export function ExerciseResultScreen() {
  const { t } = useApp();
  const { attemptId } = useParams();
  const { book, lesson, home } = useLesson();
  const goBack = useBack(home);
  const { data, failure, reload, setData } = useLoad((signal) => getSession(attemptId, { signal }), [attemptId]);
  return (
    <Page title={t('resultTitle')} back={home} actions={<IconButton icon="close_rounded" label={t('close')} onClick={goBack} />}>
      {failure ? <ErrorView failure={failure} onRetry={reload} />
        : data ? <FiguresProvider figures={book?.figures}><Result view={data} setView={setData} title={lesson?.title ?? t('lessonPracticeTitle')} subject={book?.name} home={home} goBack={goBack} /></FiguresProvider>
          : <div className="wait"><Spinner large label={t('loading')} /></div>}
    </Page>
  );
}

function Result({ view, setView, title, subject, home, goBack }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const [busy, setBusy] = useState(false);
  const [lost, setLost] = useState(null);
  const [reporting, setReporting] = useState(null);
  const { attempt } = view;
  const batch = attempt.ai_batch ?? { status: 'idle' };
  const grading = batch.status === 'grading';
  const over = !grading && batch.status !== 'idle';
  const broken = batch.status === 'failed' || (over && batch.failed_count > 0);

  const read = useCallback(async () => {
    try { setView(await getSession(attempt.id)); setLost(null); } catch (error) { setLost(toFailure(error)); }
  }, [attempt.id, setView]);
  const mark = useCallback(async () => {
    setBusy(true);
    try { await markTogether(attempt.id); } catch (error) { snack(failureMessage(t, toFailure(error))); }
    await read();
    setBusy(false);
  }, [attempt.id, read, t]);

  // Marking agreed to but never begun, such as after a lost connection, begins here, once.
  const begun = useRef(false);
  const waitsToBegin = attempt.ai_grading_mode === 'batch' && attempt.ai_marking_consent && batch.status === 'idle' && openAnswers(view).some((answer) => !isBlank(answer) && !isMarked(answer));
  useEffect(() => { if (waitsToBegin && !begun.current) { begun.current = true; void mark(); } }, [waitsToBegin, mark]);
  useEffect(() => {
    if (!grading || lost) return undefined;
    const timer = setInterval(read, EVERY);
    return () => clearInterval(timer);
  }, [grading, lost, read]);
  const was = useRef(grading);
  useEffect(() => { if (was.current && !grading) void refreshWallet(); was.current = grading; }, [grading]);
  if (lost) return <ErrorView failure={lost} onRetry={read} />;

  const items = reviewItems(view, t);
  const answers = answersOf(view);
  const open = batch.total_open || openAnswers(view).filter((answer) => !isBlank(answer)).length;
  const price = batch.price_credits ?? view.ai_grading_batch?.credits ?? attempt.ai_marking_credits ?? 0;
  const credits = t('batchCreditsAmount', { count: price, amount: fmt.integer(price) });
  // Nothing was marked for credits unless the student agreed to it.
  const credit = !open || price <= 0 || (!attempt.ai_marking_consent && !batch.charged) ? null
    : batch.charged && over ? t('batchCreditFinal', { count: open, credits })
      : broken ? t('batchCreditPending', { credits }) : t('batchCreditGrading', { count: open, credits });
  const mayRetry = attempt.ai_marking_consent && !grading && !busy && (broken || (over && items.some((item) => !settled(item))));
  return (
    <>
      <ResultReview
        title={title} subtitle={[subject, t('lessonPracticeCount', { count: view.exercises.length })].filter(Boolean).join(' · ')} items={items} credit={credit}
        grading={grading && open > 0 ? { done: batch.graded_count ?? 0, total: open, instant: view.exercises.filter((exercise) => isObjective(exercise) && isMarked(answers.get(exercise.id))).length } : null}
        onRetry={mayRetry ? mark : null} onReport={setReporting}
      >
        <Button variant="outlined" icon="replay_rounded" onClick={() => navigate(`${home}/exercises`, { replace: true })}>{t('exerciseNewSession')}</Button>
        <Button variant="text" onClick={goBack}>{t('exerciseBackToLesson')}</Button>
      </ResultReview>
      {reporting && <GradeReport answerId={reporting.answerId} onClose={() => setReporting(null)} />}
    </>
  );
}
