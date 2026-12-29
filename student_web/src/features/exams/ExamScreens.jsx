import { useEffect, useRef, useState } from 'react';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { api } from '../../core/api.js';
import { optionLetterAt } from '../../core/bidi.js';
import { toWesternDigits } from '../../core/digits.js';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { setLastAttempt } from '../../core/prefs.js';
import { Button, Chevron, ContentText, EmptyView, ErrorView, Icon, IconButton, Loading, Page, SelectField, Sheet, Spinner, snack } from '../../ui/index.jsx';
import { Enter, LibraryChip, LibraryEmpty, LibraryPage, LibrarySearch, OutlineAction, RecordButton, SectionRule, TopAction, bookFamily } from '../../ui/manuscript.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { FiguresProvider, RichText, withoutFigures } from '../content/RichText.jsx';
import { startAttempt } from '../practice/practice.js';
import { classLabel, streamLabel } from '../profile/labels.js';
import { refreshWallet, useWallet } from '../wallet/wallet.js';
import { ArchiveCard, shortDuration } from './ExamCard.jsx';
import { Path, QuestionText, StimulusBlock } from './QuestionText.jsx';
import { canAnswerAll, comparePaths, criterionText, flattenQuestions, getExam, getKeys, keyLines, listExams, loadCatalogue, unlockExam } from './exams.js';

/* ---------------------------------------------------------------- catalogue */

const FILTERS = ['subject', 'session', 'exam_year'];

export function ExamListScreen() {
  const { t, fmt } = useApp();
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
  const years = [...new Set(visible.map((exam) => exam.exam_year))].sort((a, b) => b - a);
  const without = (key) => { const { [key]: _, ...rest } = filter; return rest; };
  const narrowed = Boolean(filter.session || filter.exam_year);
  return (
    <LibraryPage menu title={t('examsTitle')} className="exams" actions={<TopAction icon="tune_rounded" label={t('filters')} badge={narrowed} onClick={() => setChoosing(true)} />}>
      <div className="search-bar"><LibrarySearch value={query} label={t('searchExamsHint')} onChange={(value) => change(filter, value)} /></div>
      <div className="lib-chips" role="group" aria-label={t('subject')}>
        <LibraryChip selected={!filter.subject} onClick={() => change(without('subject'))}>{t('allChip')}</LibraryChip>
        {[...new Set([...(catalogue.data?.subjects ?? []), ...(filter.subject ? [filter.subject] : [])])].map((subject) => <LibraryChip key={subject} selected={filter.subject === subject} onClick={() => change({ ...filter, subject })}><bdi>{subject}</bdi></LibraryChip>)}
        {['session', 'exam_year'].filter((key) => filter[key]).map((key) => <LibraryChip key={key} icon="close_rounded" aria-label={`${t('removeFilter')}: ${filter[key]}`} aria-pressed={undefined} onClick={() => change(without(key))}><bdi>{fmt.shape(filter[key])}</bdi></LibraryChip>)}
      </div>
      {list.status === 'loading' && <ArchiveSkeleton />}
      {list.status === 'failed' && <ErrorView failure={list.failure} onRetry={list.reload} />}
      {list.data && visible.length === 0 && (
        <LibraryEmpty icon="inventory_2_outlined" title={t('noExams')} body={t('noExamsHint')}>{active && <Button onClick={() => change({})}>{t('clearFilters')}</Button>}</LibraryEmpty>
      )}
      {list.data && years.map((year) => {
        const papers = visible.filter((exam) => exam.exam_year === year);
        return (
          <section key={year}>
            <div className="section-rule year-rule"><h2 className="m-year-numeral">{fmt.shape(String(year))}</h2><span className="ms-label">{t('examsInYear', { count: papers.length })}</span></div>
            <ul className="stack stretch gap-xs">{papers.map((exam) => <li key={exam.id}><ArchiveCard exam={exam} /></li>)}</ul>
          </section>
        );
      })}
      {list.data && list.data.items.length < list.data.total && <div style={{ paddingBlockStart: 16 }}><Button loading={more} onClick={loadMore}>{t('loadMore')}</Button></div>}
      {choosing && <FilterSheet filter={filter} catalogue={catalogue.data} onClose={() => setChoosing(false)} onApply={(next) => { setChoosing(false); change(next); }} />}
    </LibraryPage>
  );
}

function ArchiveSkeleton() {
  const { t } = useApp();
  return (
    <div role="status" aria-label={t('loading')} className="stack stretch gap-xs" style={{ paddingBlockStart: 12 }}>
      <div className="skeleton" style={{ width: 64, height: 18, marginBlockEnd: 4 }} />
      {[0, 1, 2, 3].map((key) => <div key={key} className="archive-card blank stack gap-xs"><div className="skeleton" style={{ width: 120, height: 12 }} /><div className="skeleton" style={{ width: 180, height: 9 }} /><div className="skeleton" style={{ width: 140, height: 9, marginBlockStart: 'auto' }} /></div>)}
    </div>
  );
}

function FilterSheet({ filter, catalogue, onApply, onClose }) {
  const { t, fmt } = useApp();
  const [draft, setDraft] = useState(filter);
  const fields = [['session', 'session', 'allSessions', catalogue?.sessions], ['exam_year', 'year', 'allYears', catalogue?.years]];
  const set = (key, value) => setDraft(({ [key]: old, ...rest }) => (value && value !== old ? { ...rest, [key]: value } : rest));
  return (
    <Sheet title={t('filterTitle')} onClose={onClose} className="paper">
      <div className="stack stretch" style={{ gap: 14 }}>
        {fields.filter(([, , , values]) => values?.length).map(([key, label, none, values]) => (values.length > 12
          ? <SelectField key={key} label={t(label)} noneLabel={t(none)} value={draft[key]} options={values.map((value) => ({ value: String(value), label: fmt.shape(String(value)) }))} onChange={(value) => set(key, value)} />
          : (
            <div key={key} role="group" aria-label={t(label)}>
              <p className="m-label">{t(label)}</p>
              <div className="lib-chips wrap" style={{ '--edge': '0px' }}>{values.map((value) => <LibraryChip key={value} selected={draft[key] === String(value)} onClick={() => set(key, String(value))}><bdi>{fmt.shape(String(value))}</bdi></LibraryChip>)}</div>
            </div>
          )))}
        <div className="row" style={{ paddingBlockStart: 6 }}>
          <Button variant="text" className="grow accent-ink" onClick={() => setDraft(({ subject }) => (subject ? { subject } : {}))}>{t('clearFilters')}</Button>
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

/** Finished rounds and the one still open. An older server has no such list, and the paper works without it. */
const listAttempts = (id, signal) => api.get(`/practice/exams/${id}/attempts`, { signal }).then((body) => body.items ?? [], () => []);

export function ExamDetailScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { status, data: exam, failure, reload } = useLoad((signal) => getExam(id, { signal }), [id], `exam.${id}`);
  return (
    <LibraryPage back="/exams" name={exam?.subject ?? t('examsTitle')} className="exam">
      {status === 'loading' && <div style={{ display: 'grid', placeItems: 'center', minHeight: '40dvh' }}><Spinner large label={t('loading')} /></div>}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {exam && <ExamDetail exam={exam} onUnlocked={reload} />}
    </LibraryPage>
  );
}

function Cover({ exam }) {
  const { t, fmt } = useApp();
  const stats = [
    exam.leaf_question_count > 0 && [fmt.integer(exam.leaf_question_count), t('statQuestions')],
    exam.total_marks > 0 && [fmt.marks(exam.total_marks), t('statMarks')],
    exam.duration_minutes > 0 && [shortDuration(t, exam.duration_minutes), t('statDuration')],
  ].filter(Boolean);
  return (
    <div className={`document-cover book-${bookFamily(exam.subject)}`}>
      <p className="row" style={{ alignItems: 'baseline', gap: 10 }}><span className="m-year-numeral">{fmt.shape(String(exam.exam_year))}</span><span className="m-meta one-line" dir="auto">{exam.session}</span></p>
      <ContentText as="h1" className="m-display-title two-lines follow">{exam.subject}</ContentText>
      {exam.class_level && <p className="m-meta">{classLabel(t, exam.class_level)}</p>}
      {stats.length > 0 && <dl className="stats">{stats.map(([value, label]) => <div key={label}><dd>{value}</dd><dt className="m-meta">{label}</dt></div>)}</dl>}
    </div>
  );
}

function ExamDetail({ exam, onUnlocked }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const unlocked = canAnswerAll(exam);
  const attempts = useLoad((signal) => listAttempts(exam.id, signal), [exam.id]);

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
    navigate(`/practice/session/${attempt.id}/start`);
  });
  return (
    <div className="stack stretch">
      <Enter name={`exam.${exam.id}.0`}><Cover exam={exam} /></Enter>
      <Enter name={`exam.${exam.id}.1`} delay={60} style={{ paddingBlockStart: 16 }}>
        {unlocked
          ? <RecordButton icon="play_arrow_rounded" loading={busy} disabled={!exam.practice_enabled} onClick={practise}>{t('startPractice')}</RecordButton>
          : <RecordButton coin icon="monetization_on_outlined" loading={busy} onClick={() => setAsking(true)}>{t('unlockFor', { count: fmt.integer(exam.unlock_cost) })}</RecordButton>}
        {!exam.practice_enabled && <p className="m-meta" style={{ padding: '6px 2px 0', fontSize: 'calc(12px * var(--text-scale))', lineHeight: 1.6 }}>{t('practiceDisabledHint')}</p>}
      </Enter>
      <Enter name={`exam.${exam.id}.2`} delay={120} className="stack stretch gap-xs" style={{ paddingBlockStart: 10 }}>
        <OutlineAction icon="description_outlined" to={`/exams/${exam.id}/paper`}>{t(unlocked ? 'paperViewer' : 'previewQuestions')}</OutlineAction>
        {unlocked && <OutlineAction icon="key_outlined" to={`/exams/${exam.id}/keys`}>{t('viewKeys')}</OutlineAction>}
      </Enter>
      {attempts.data?.length > 0 && (
        <section style={{ paddingBlockStart: 24 }}>
          <SectionRule title={t('attemptHistory')} />
          <ul className="stack stretch" style={{ gap: 6, paddingBlockStart: 10 }}>{attempts.data.map((attempt) => <li key={attempt.id}><AttemptRow attempt={attempt} total={exam.total_marks} /></li>)}</ul>
        </section>
      )}
      {exam.instructions?.trim() && <section style={{ paddingBlockStart: 24 }}><SectionRule title={t('instructions')} /><div style={{ paddingBlockStart: 10 }}><ExpandableText text={exam.instructions.trim()} /></div></section>}
      {!unlocked && (
        <div className="locked-panel">
          <p className="row"><span className="accent-ink"><Icon name="lock_outline_rounded" size={18} /></span><span className="m-item-title grow">{t('locked')}</span><span className="m-label gold-ink" style={{ fontWeight: 700 }}>{t('creditsCount', { count: exam.unlock_cost ?? 0 })}</span></p>
          <p className="m-meta" style={{ paddingBlockStart: 6, fontSize: 'calc(12px * var(--text-scale))', lineHeight: 1.6 }}>{t('lockedQuestionHint')}</p>
        </div>
      )}
      {asking && <UnlockSheet exam={exam} onUnlock={unlock} onClose={() => setAsking(false)} />}
    </div>
  );
}

function AttemptRow({ attempt, total }) {
  const { t, fmt } = useApp();
  const open = attempt.status === 'open';
  const awarded = fmt.marks(attempt.awarded_marks ?? 0);
  return (
    <Link className="attempt-row" to={`/practice/session/${attempt.id}${open ? '' : '/result'}`}>
      <span className={open ? 'gold-ink' : 'accent-ink'}><Icon name={open ? 'play_circle_outline_rounded' : 'check_circle_outline_rounded'} size={18} /></span>
      <span className="grow"><span className="m-label one-line" style={{ display: 'block', fontWeight: 700, color: 'var(--ms-ink)' }}>{open ? t('attemptInProgress') : total > 0 ? t('attemptScore', { awarded, total: fmt.marks(total) }) : awarded}</span><span className="m-meta">{fmt.date(attempt.closed_at ?? attempt.started_at)}</span></span>
      <Chevron size={18} />
    </Link>
  );
}

function UnlockSheet({ exam, onUnlock, onClose }) {
  const { t, fmt } = useApp();
  const { snapshot } = useWallet();
  const short = snapshot && snapshot.available < exam.unlock_cost;
  return (
    <Sheet title={t('unlockConfirmTitle')} onClose={onClose} className="paper unlock">
      <ContentText as="p" className="m-meta follow" style={{ fontSize: 'calc(12px * var(--text-scale))', marginBlockStart: -14 }}>{`${exam.subject} · ${exam.session} ${exam.exam_year}`}</ContentText>
      <p className="big-price"><span className="gold"><Icon name="monetization_on_outlined" size={26} /></span><span className="m-year-numeral" aria-hidden="true">{fmt.integer(exam.unlock_cost)}</span><span className="sr-only">{t('creditsCount', { count: exam.unlock_cost })}</span></p>
      <p className="m-meta center" style={{ fontSize: 'calc(12px * var(--text-scale))' }}>{t('locked')}</p>
      <p className="row m-label" style={{ paddingBlock: '14px 16px', fontSize: 'calc(14px * var(--text-scale))' }}><span className="grow">{t('availableCredits')}</span><b style={{ color: 'var(--ms-ink)' }}>{snapshot ? fmt.integer(snapshot.available) : '—'}</b></p>
      {short ? <RecordButton icon="add_card_rounded" to="/packages">{t('topUpBalance')}</RecordButton> : <RecordButton icon="lock_open_rounded" onClick={onUnlock}>{t('unlock')}</RecordButton>}
      <Button variant="text" wide className="accent-ink" onClick={onClose}>{t('cancel')}</Button>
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
const ContentTextBox = ({ refTo, text, open }) => <p ref={refTo} dir="auto" className={`t-body-medium content ${open ? '' : 'four-lines'}`} style={{ lineHeight: 1.8, color: 'var(--ms-ink-soft)' }}>{text}</p>;

/* ------------------------------------------------------------ reading paper */

const sectionOf = (entry) => entry?.sections.at(-1);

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
                    <QuestionText question={question} />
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
  const lines = keyLines(item.key, { type: question?.type, options: question?.options, text: question?.text, language });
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
