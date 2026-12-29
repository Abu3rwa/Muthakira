import { useEffect, useRef, useState } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { optionLetterAt } from '../../core/bidi.js';
import { toWesternDigits } from '../../core/digits.js';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { setLastAttempt } from '../../core/prefs.js';
import { Button, Card, ContentText, EmptyView, ErrorView, Icon, IconButton, Loading, Page, SelectField, Sheet, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FigureByKey, FiguresProvider, RichText, withoutFigures } from '../content/RichText.jsx';
import { startAttempt } from '../practice/practice.js';
import { classLabel, streamLabel } from '../profile/AccountScreens.jsx';
import { refreshWallet, useWallet } from '../wallet/wallet.js';
import { ExamCard } from './ExamCard.jsx';
import { canAnswerAll, comparePaths, criterionText, flattenQuestions, getExam, getKeys, keyLines, listExams, loadCatalogue, unlockExam } from './exams.js';

/* ---------------------------------------------------------------- catalogue */

const FILTERS = ['subject', 'session', 'exam_year'];

export function ExamListScreen() {
  const { t } = useApp();
  const [params, setParams] = useSearchParams();
  const filter = Object.fromEntries(FILTERS.map((name) => [name, params.get(name)]).filter(([, value]) => value));
  const active = Object.keys(filter).length > 0;
  const query = params.get('q') ?? '';
  const name = `exams.${JSON.stringify(filter)}`;
  const list = useLoad((signal) => listExams({ ...filter, signal }), [], name);
  const catalogue = useLoad((signal) => loadCatalogue({ signal }), [], 'exams.catalogue');
  const [more, setMore] = useState(false);
  const [choosing, setChoosing] = useState(false);

  const change = (next, search = query) => setParams({ ...next, ...(search ? { q: search } : {}) }, { replace: true });
  async function loadMore() {
    setMore(true);
    try {
      const next = await listExams({ ...filter, skip: list.data.items.length });
      list.setData((old) => ({ ...next, items: [...old.items, ...next.items.filter((item) => !old.items.some(({ id }) => id === item.id))] }));
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
    }
    setMore(false);
  }
  const words = toWesternDigits(query.trim().toLowerCase());
  const visible = (list.data?.items ?? []).filter((exam) => !words || String(exam.exam_year) === words
    || [exam.subject, exam.session, classLabel(t, exam.class_level)].some((text) => text?.toLowerCase().includes(words)));
  return (
    <Page title={t('examsTitle')} actions={<IconButton icon="tune_rounded" label={t('filters')} onClick={() => setChoosing(true)} />}>
      <div className="stack stretch gap-sm">
        <div className="search field-box">
          <Icon name="search_rounded" />
          <input className="field-input" type="search" value={query} placeholder={t('searchExams')} aria-label={t('searchExams')} onChange={(event) => change(filter, event.target.value)} />
          {query && <IconButton icon="close_rounded" label={t('clearSearch')} onClick={() => change(filter, '')} />}
        </div>
        {active && (
          <div className="row wrap">
            {FILTERS.filter((key) => filter[key]).map((key) => (
              <button key={key} type="button" className="chip t-label-large" aria-label={`${t('removeFilter')}: ${filter[key]}`} onClick={() => { const { [key]: _, ...rest } = filter; change(rest); }}><bdi>{filter[key]}</bdi><Icon name="close_rounded" size={18} /></button>
            ))}
            <Button variant="text" onClick={() => change({})}>{t('clearFilters')}</Button>
          </div>
        )}
        {list.status === 'loading' && <Loading count={3} lines={3} />}
        {list.status === 'failed' && <ErrorView failure={list.failure} onRetry={list.reload} />}
        {list.data && (visible.length === 0
          ? <EmptyView title={t('noExams')} message={t('noExamsHint')} icon="menu_book_outlined">{active && <Button wide={false} onClick={() => change({})}>{t('clearFilters')}</Button>}</EmptyView>
          : <ul className="stack stretch gap-sm">{visible.map((exam) => <li key={exam.id}><ExamCard exam={exam} /></li>)}</ul>)}
        {list.data && list.data.items.length < list.data.total && <Button variant="outlined" loading={more} onClick={loadMore}>{t('loadMore')}</Button>}
      </div>
      {choosing && <FilterSheet filter={filter} catalogue={catalogue.data} onClose={() => setChoosing(false)} onApply={(next) => { setChoosing(false); change(next); }} />}
    </Page>
  );
}

function FilterSheet({ filter, catalogue, onApply, onClose }) {
  const { t } = useApp();
  const [draft, setDraft] = useState(filter);
  const fields = [['subject', 'subject', 'allSubjects', catalogue?.subjects], ['session', 'session', 'allSessions', catalogue?.sessions], ['exam_year', 'year', 'allYears', catalogue?.years]];
  return (
    <Sheet title={t('filters')} onClose={onClose}>
      <div className="stack stretch gap-md">
        {fields.filter(([, , , values]) => values?.length).map(([key, label, none, values]) => (
          <SelectField key={key} label={t(label)} noneLabel={t(none)} value={draft[key]} options={values.map((value) => ({ value: String(value), label: String(value) }))}
            onChange={(value) => setDraft(({ [key]: _, ...rest }) => (value ? { ...rest, [key]: value } : rest))} />
        ))}
        <div className="row" style={{ gap: 'var(--space-sm)', paddingBlockStart: 'var(--space-xs)' }}>
          <Button variant="outlined" className="grow" onClick={() => setDraft({})}>{t('clearFilters')}</Button>
          <Button className="grow" onClick={() => onApply(draft)}>{t('apply')}</Button>
        </div>
      </div>
    </Sheet>
  );
}

/* ---------------------------------------------------------------- one paper */

const useFacts = () => {
  const { t, fmt } = useApp();
  return (exam, count = exam.leaf_question_count ?? 0) => [
    t('questionCount', { count }), t('totalMarks', { count: fmt.marks(exam.total_marks ?? 0) }),
    exam.duration_minutes > 0 ? t('durationMinutes', { count: exam.duration_minutes }) : null,
  ].filter(Boolean).join(' · ');
};

export function ExamDetailScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { status, data: exam, failure, reload } = useLoad((signal) => getExam(id, { signal }), [id], `exam.${id}`);
  return (
    <Page title={exam?.subject ?? t('examsTitle')} back="/exams">
      {status === 'loading' && <Loading count={2} lines={4} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {exam && <ExamDetail exam={exam} onUnlocked={reload} />}
    </Page>
  );
}

function ExamDetail({ exam, onUnlocked }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const facts = useFacts();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const unlocked = canAnswerAll(exam);

  async function run(work) {
    setBusy(true);
    try { await work(); } catch (error) { snack(failureMessage(t, toFailure(error))); }
    setBusy(false);
  }
  const unlock = () => run(async () => {
    setAsking(false);
    await unlockExam(exam.id);
    void refreshWallet();
    snack(t('unlockSuccess'));
    onUnlocked();
  });
  const practise = () => run(async () => {
    const attempt = await startAttempt(exam.id);
    setLastAttempt(exam.id, attempt.id);
    navigate(`/practice/session/${attempt.id}`);
  });
  return (
    <div className="stack stretch gap-lg">
      <div className="stack stretch gap-md">
        <Card className="row" style={{ gap: 'var(--space-md)' }}>
          <span className="cover-bar" />
          <div className="grow"><ContentText as="h2" className="t-headline-small">{exam.subject}</ContentText><ContentText as="p" className="t-body-small muted">{[`${exam.session} ${exam.exam_year}`, classLabel(t, exam.class_level)].filter(Boolean).join(' · ')}</ContentText></div>
        </Card>
        <p className="t-body-medium muted">{facts(exam)}</p>
      </div>
      {exam.instructions?.trim() && <section className="stack stretch gap-xs"><h2 className="t-title-medium">{t('instructions')}</h2><ExpandableText text={exam.instructions.trim()} /></section>}
      <div className="stack stretch gap-sm">
        {unlocked
          ? <Button icon="edit_note_rounded" loading={busy} disabled={!exam.practice_enabled} onClick={practise}>{t('startPractice')}</Button>
          : (
            <>
              <div className="notice-panel stack gap-xs"><p className="row t-title-small"><span className="muted"><Icon name="lock_outline_rounded" size={20} /></span>{t('lockedFor', { count: fmt.integer(exam.unlock_cost) })}</p><p className="t-body-small muted">{t('lockedQuestionHint')}</p></div>
              <Button loading={busy} onClick={() => setAsking(true)}>{t('unlockFor', { count: fmt.integer(exam.unlock_cost) })}</Button>
            </>
          )}
        {!exam.practice_enabled && <p className="t-body-small muted">{t('practiceDisabledHint')}</p>}
        <Button variant="outlined" icon="description_outlined" to={`/exams/${exam.id}/paper`}>{t(unlocked ? 'paperViewer' : 'previewQuestions')}</Button>
        {unlocked && <Button variant="outlined" icon="key_outlined" to={`/exams/${exam.id}/keys`}>{t('viewKeys')}</Button>}
      </div>
      {asking && <UnlockSheet exam={exam} onUnlock={unlock} onClose={() => setAsking(false)} />}
    </div>
  );
}

function UnlockSheet({ exam, onUnlock, onClose }) {
  const { t, fmt } = useApp();
  const { snapshot } = useWallet();
  const short = snapshot && snapshot.available < exam.unlock_cost;
  return (
    <Sheet title={t('unlockConfirmTitle')} onClose={onClose}>
      <div className="stack stretch gap-xs">
        <ContentText as="p" className="t-body-small muted">{`${exam.subject} · ${exam.session} ${exam.exam_year}`}</ContentText>
        <p className="row" style={{ paddingBlockStart: 'var(--space-xs)' }}><span className="grow">{t('locked')}</span><span className="t-title-medium" style={{ color: 'var(--primary)' }}>{t('creditsCount', { count: exam.unlock_cost })}</span></p>
        <p className="row"><span className="grow">{t('availableCredits')}</span><span className="t-title-medium">{snapshot ? fmt.integer(snapshot.available) : '—'}</span></p>
        <div className="stack stretch gap-xs" style={{ paddingBlockStart: 'var(--space-md)' }}>
          {short ? <Button to="/packages">{t('topUpBalance')}</Button> : <Button onClick={onUnlock}>{t('unlock')}</Button>}
          <Button variant="outlined" onClick={onClose}>{t('cancel')}</Button>
        </div>
      </div>
    </Sheet>
  );
}

function ExpandableText({ text }) {
  const { t } = useApp();
  const box = useRef(null);
  const [open, setOpen] = useState(false);
  const [long, setLong] = useState(false);
  useEffect(() => { if (!open) setLong(box.current.scrollHeight > box.current.clientHeight + 1); }, [text, open]);
  return (
    <div>
      <ContentTextBox refTo={box} text={text} open={open} />
      {long && <Button variant="text" aria-expanded={open} style={{ paddingInline: 0 }} onClick={() => setOpen(!open)}>{t(open ? 'showLess' : 'showMore')}</Button>}
    </div>
  );
}
const ContentTextBox = ({ refTo, text, open }) => <p ref={refTo} dir="auto" className={`t-body-medium content ${open ? '' : 'four-lines'}`} style={{ lineHeight: 1.6 }}>{text}</p>;

/* ------------------------------------------------------------ reading paper */

const sectionOf = (entry) => entry?.sections.at(-1);
export const Path = ({ children }) => <span className="path-pill t-label-small" dir="ltr">{children}</span>;

export function StimulusBlock({ stimulus }) {
  return (
    <div className="stimulus stack stretch gap-xxs">
      {stimulus.title && <ContentText as="p" className="t-label-large muted">{stimulus.title}</ContentText>}
      {stimulus.kind === 'figure'
        ? <FigureByKey name={stimulus.figure_key ?? stimulus.text} />
        : <RichText className={`reading ${stimulus.text.length > 600 ? 'reading-long' : ''}`}>{stimulus.text}</RichText>}
    </div>
  );
}

export function PaperScreen() {
  const { t, fmt } = useApp();
  const { id } = useParams();
  const { status, data: exam, failure, reload } = useLoad((signal) => getExam(id, { signal }), [id], `exam.${id}`);
  const facts = useFacts();
  const [contents, setContents] = useState(false);
  const entries = exam ? flattenQuestions(exam) : [];
  const jump = (index) => {
    setContents(false);
    requestAnimationFrame(() => {
      const target = document.getElementById(`question-${index}`);
      target?.scrollIntoView({ behavior: window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth', block: 'start' });
      target?.focus({ preventScroll: true });
    });
  };
  return (
    <Page title={exam?.subject ?? t('paperViewer')} back={`/exams/${id}`} actions={entries.length > 0 && <IconButton icon="toc_rounded" label={t('paperContents')} onClick={() => setContents(true)} />}>
      {status === 'loading' && <Loading count={4} lines={3} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {exam && entries.length === 0 && <EmptyView title={t('emptyTitle')} message={t('questionCount', { count: 0 })} icon="menu_book_rounded" />}
      {entries.length > 0 && (
        <FiguresProvider figures={exam.figures}>
          <div dir={exam.language === 'en' ? 'ltr' : 'rtl'}>
            <header className="stack gap-xxs" style={{ paddingBlockEnd: 'var(--space-lg)' }}>
              <p className="t-label-large muted">{exam.session} {exam.exam_year}</p>
              <h2 className="t-headline-small">{exam.subject}</h2>
              <p className="t-body-small muted"><bdi>{[classLabel(t, exam.class_level), streamLabel(t, exam.stream)].filter(Boolean).join(' · ')}</bdi></p>
              <p className="t-body-small muted"><bdi>{facts(exam, entries.length)}</bdi></p>
              {exam.instructions?.trim() && <div className="aside" style={{ marginBlockStart: 'var(--space-md)' }}><p className="t-label-large muted">{t('instructions')}</p><RichText className="reading">{exam.instructions.trim()}</RichText></div>}
            </header>
            <hr className="divider" />
            {entries.map((entry, index) => {
              const { question, stimulus } = entry;
              const section = sectionOf(entry);
              const previous = entries[index - 1];
              return (
                <article key={question.id} id={`question-${index}`} tabIndex={-1} className="paper-question">
                  {section && sectionOf(previous)?.id !== section.id && <div style={{ paddingBlock: 'var(--space-lg) var(--space-xs)' }}><p className="t-label-small muted" dir="ltr" style={{ textAlign: 'end' }}><bdi>{section.path}</bdi></p><RichText className="t-title-small">{section.text}</RichText></div>}
                  {stimulus && previous?.stimulus?.id !== stimulus.id && <div style={{ paddingBlock: 'var(--space-sm)' }}><StimulusBlock stimulus={stimulus} /></div>}
                  <div className="stack stretch gap-xs" style={{ paddingBlock: 'var(--space-sm)' }}>
                    <p className="row"><Path>{question.path}</Path><bdi className="t-label-small muted">{t('marksAwarded', { value: fmt.marks(question.marks) })}</bdi></p>
                    <RichText className="t-body-large prompt">{question.text}</RichText>
                    {question.options.length > 0 && !['matrix_input', 'truth_table'].includes(question.type) && (
                      <ol className="stack stretch gap-xxs" style={{ paddingBlockStart: 4 }}>{question.options.map((option, at) => (
                        <li key={at} className="row t-body-large" style={{ alignItems: 'baseline' }}><span style={{ width: 28, fontWeight: 600, flex: 'none' }}>{optionLetterAt(exam.language, at) || at + 1}.</span><RichText className="grow">{option}</RichText></li>
                      ))}</ol>
                    )}
                  </div>
                  <hr className="divider" />
                </article>
              );
            })}
          </div>
        </FiguresProvider>
      )}
      {contents && (
        <Sheet title={t('paperContents')} onClose={() => setContents(false)}>
          <ol className="bleed">{entries.map((entry, index) => {
            const section = sectionOf(entry);
            return (
              <li key={entry.question.id}>
                {section && sectionOf(entries[index - 1])?.id !== section.id && <ContentText as="p" className="t-title-small two-lines contents-section">{withoutFigures(section.text)}</ContentText>}
                <button type="button" className="tile" onClick={() => jump(index)}><Path>{entry.question.path}</Path><ContentText className="grow one-line">{withoutFigures(entry.question.text)}</ContentText><bdi className="t-label-small muted">{t('marksAwarded', { value: fmt.marks(entry.question.marks) })}</bdi></button>
              </li>
            );
          })}</ol>
        </Sheet>
      )}
    </Page>
  );
}

/* -------------------------------------------------------------- answer keys */

const hasContent = (item) => (item.key !== null && item.key !== undefined) || item.model_answer?.trim() || item.explanation?.trim() || item.criteria?.length;

export function AnswerKeysScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { status, data, failure, reload } = useLoad(async (signal) => {
    const keys = await getKeys(id, { signal });
    // The paper says what kind each question is, so its key reads properly.
    const exam = await getExam(id, { signal }).catch(() => null);
    return { keys, exam };
  }, [id], `exam.${id}.keys`);
  const questions = new Map((data?.exam ? flattenQuestions(data.exam) : []).map(({ question }) => [question.id, question]));
  const items = (data?.keys.items ?? []).filter(hasContent).sort((a, b) => comparePaths(a.path, b.path));
  return (
    <Page title={t('viewKeys')} back={`/exams/${id}`}>
      {status === 'loading' && <Loading count={4} lines={2} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {data && items.length === 0 && <EmptyView title={t('emptyTitle')} message={t('keyUnavailable')} icon="key_outlined" />}
      {items.length > 0 && <FiguresProvider figures={data.keys.figures}>{items.map((item) => <KeyBlock key={item.id} item={item} question={questions.get(item.id)} language={data.exam?.language} />)}</FiguresProvider>}
    </Page>
  );
}

function KeyBlock({ item, question, language }) {
  const { t } = useApp();
  const lines = keyLines(item.key, { type: question?.type, options: question?.options, language });
  const model = item.model_answer?.trim();
  const explanation = item.explanation?.trim();
  return (
    <article className="key-block stack stretch gap-sm">
      <div className="stack stretch gap-xs">
        <p className="row"><Path>{item.path}</Path><span className="t-label-small muted">{t('answerKey')}</span></p>
        {lines.length > 0 ? lines.map((line, index) => <RichText key={index} className="reading">{line}</RichText>) : !model && <p className="muted">{t('keyUnavailable')}</p>}
      </div>
      {explanation && <div><h2 className="t-label-large">{t('explanation')}</h2><RichText className="t-body-medium roomy">{explanation}</RichText></div>}
      {model && <div><h2 className="t-label-large">{t('modelAnswer')}</h2><RichText className="reading">{model}</RichText></div>}
      {item.criteria?.length > 0 && <div><h2 className="t-label-large">{t('criteria')}</h2><ul className="bullets">{item.criteria.map((criterion, index) => <li key={index}><RichText className="t-body-medium">{criterionText(criterion)}</RichText></li>)}</ul></div>}
      <hr className="divider" />
    </article>
  );
}
