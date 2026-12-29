import { useRef, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { setLastAttempt } from '../../core/prefs.js';
import { Button, Card, ContentText, ErrorView, IconButton, Loading, Page, SectionHeader, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider, RichText } from '../content/RichText.jsx';
import { keyLines } from '../exams/exams.js';
import { QuestionText } from '../exams/QuestionText.jsx';
import { classLabel, streamLabel } from '../profile/AccountScreens.jsx';
import { useCreditLabel } from './Marking.jsx';
import { creditOf } from './answers.js';
import { loadAttempt, recordsOf, startAttempt } from './practice.js';

export function ResultScreen() {
  const { t } = useApp();
  const { attemptId } = useParams();
  const navigate = useNavigate();
  const { data, failure, reload } = useLoad((signal) => loadAttempt(attemptId, { signal }), [attemptId]);
  return (
    <Page title={t('resultTitle')} back="/practice" actions={<IconButton icon="close_rounded" label={t('close')} onClick={() => navigate('/exams')} />}>
      {failure ? <ErrorView failure={failure} onRetry={reload} /> : data ? <Result {...data} /> : <Loading count={3} lines={3} />}
    </Page>
  );
}

const sum = (items, pick) => items.reduce((total, item) => total + (pick(item) ?? 0), 0);

function Result({ view, paper, entries, language }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const review = useRef(null);
  const [starting, setStarting] = useState(false);
  const records = recordsOf(view);
  const awarded = sum(view.answers, (record) => record.awarded_marks);
  const total = paper.total_marks ?? sum(entries, ({ question }) => question.marks);
  const pending = view.answers.some((record) => record.marking_status !== 'marked');
  const groups = [];
  for (const entry of entries) {
    const section = entry.sections.at(-1) ?? null;
    let group = groups.find((item) => item.section?.id === section?.id);
    if (!group) groups.push(group = { section, entries: [] });
    group.entries.push(entry);
  }
  async function again() {
    setStarting(true);
    try {
      const attempt = await startAttempt(view.attempt.exam_id);
      setLastAttempt(view.attempt.exam_id, attempt.id);
      navigate(`/practice/session/${attempt.id}`, { replace: true });
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
      setStarting(false);
    }
  }
  return (
    <FiguresProvider figures={paper.figures}>
      <div className="stack stretch gap-lg">
        <div className="stack stretch gap-sm">
          {paper.subject && <div><ContentText as="h2" className="t-title-medium">{`${paper.subject} · ${paper.session} ${paper.exam_year}`}</ContentText><p className="t-body-small muted">{[classLabel(t, paper.class_level), streamLabel(t, paper.stream)].filter(Boolean).join(' · ')}</p></div>}
          <section className="card primary stack stretch gap-xs" style={{ padding: 'var(--space-lg)', border: 0 }}>
            <p className="t-label-large">{t(pending ? 'provisionalScore' : 'finalScore')}</p>
            <p className="t-display-small">{t('scoreOf', { awarded: fmt.marks(awarded), total: fmt.marks(total) })}</p>
            <div className="bar thick" aria-hidden="true"><span style={{ width: `${total > 0 ? Math.min(100, (awarded / total) * 100) : 0}%` }} /></div>
            {pending && <p className="t-body-small">{t('resultPendingNote')}</p>}
          </section>
          <Button icon="rate_review_rounded" onClick={() => { review.current.scrollIntoView({ block: 'start' }); review.current.focus({ preventScroll: true }); }}>{t('reviewAnswers')}</Button>
        </div>
        <section>
          <SectionHeader title={t('sectionBreakdown')} />
          <Card pad={false} className="divided">{groups.map(({ section, entries: items }) => (
            <div key={items[0].question.id} className="row" style={{ padding: 'var(--space-sm) var(--space-md)', gap: 'var(--space-md)' }}>
              <div className="grow">{section?.text ? <RichText className="t-body-large">{section.text}</RichText> : <p className="t-body-large">{t('practiceTitle')}</p>}</div>
              <bdi className="t-label-medium">{t('scoreOf', { awarded: fmt.marks(sum(items, ({ question }) => records.get(question.id)?.awarded_marks)), total: fmt.marks(sum(items, ({ question }) => question.marks)) })}</bdi>
            </div>
          ))}</Card>
        </section>
        <section ref={review} tabIndex={-1} className="paper-question">
          <SectionHeader title={t('reviewAnswers')} />
          <div className="divided">{entries.map(({ question }) => <ReviewRow key={question.id} question={question} record={records.get(question.id)} language={language} />)}</div>
        </section>
        <div className="stack stretch gap-xs">
          <Button variant="outlined" icon="replay_rounded" loading={starting} onClick={again}>{t('newPractice')}</Button>
          <Button variant="text" to="/exams">{t('backToExams')}</Button>
        </div>
      </div>
    </FiguresProvider>
  );
}

const INK = { pending: 'ink-info', full: 'ink-success', partial: 'ink-warning', zero: 'ink-danger' };

function ReviewRow({ question, record, language }) {
  const { t, fmt } = useApp();
  const label = useCreditLabel();
  const credit = record && creditOf(record, question.marks);
  const words = !record ? t('noAnswer') : credit === 'pending' ? t('pendingLabel') : label(record, question.marks);
  const lines = record ? keyLines(record.answer, { ...question, language }) : [];
  return (
    <article className="stack stretch gap-xs" style={{ paddingBlock: 'var(--space-sm)' }}>
      <p className="row t-label-large"><bdi>{question.path}</bdi><span className={`grow t-label-medium ${INK[credit] ?? 'muted'}`} style={{ textAlign: 'end' }}>{words}{credit === 'full' && ` · ${t('marksAwarded', { value: fmt.marks(record.awarded_marks) })}`}</span></p>
      <QuestionText question={question} className="t-body-medium" />
      {record && <div><p className="t-label-small muted">{t('yourAnswer')}</p>{lines.map((line, index) => <RichText key={index} className="t-body-medium">{line}</RichText>)}</div>}
      {record?.ai_feedback && <p dir="auto" className="t-body-small muted">{record.ai_feedback}</p>}
    </article>
  );
}
