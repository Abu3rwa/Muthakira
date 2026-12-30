import { memo, useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import { containsArabic } from '../../core/digits.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, Chevron, ContentText, Icon, IconButton, Page, Sheet, TextField, snack } from '../../ui/index.jsx';
import { useOnline } from '../../ui/useOnline.js';
import { FiguresProvider } from '../content/RichText.jsx';
import { BookGate } from './SubjectScreen.jsx';
import { Blocks } from './content/Blocks.jsx';
import { Rich } from './content/Rich.jsx';
import { blocksOf, searchLesson } from './content/text.js';
import { useBook } from './library.js';
import { bookStats, isDone, savePlace, setLessonDone, setMark, useStudy } from './study.js';
import { PART_ROLES, nameFrom } from './taxonomy.js';

export function LessonScreen() {
  const { t } = useApp();
  const { id, lessonId } = useParams();
  const state = useBook(id);
  const unit = state.book?.units.find((item) => item.lessons.some((lesson) => lesson.id === lessonId));
  const lesson = unit?.lessons.find((item) => item.id === lessonId);
  const gate = state.status === 'ready' && !lesson ? { ...state, status: 'missing' } : state;
  if (lesson) return <Lesson key={lesson.id} book={state.book} unit={unit} lesson={lesson} />;
  return <Page title={t('subjectsTitle')} back={`/subjects/${id}`}><BookGate state={gate}>{() => null}</BookGate></Page>;
}

const still = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
const scrollTo = (top) => window.scrollTo({ top, behavior: still() ? 'auto' : 'smooth' });
const partNode = (id) => document.getElementById(`part-${id}`);
const goTo = (id) => partNode(id)?.scrollIntoView?.({ behavior: still() ? 'auto' : 'smooth', block: 'start' });
const howFar = () => { const room = document.documentElement.scrollHeight - window.innerHeight; return room > 0 ? Math.min(1, Math.max(0, window.scrollY / room)) : 0; };
const PLAIN = 'text';

function Lesson({ book, unit, lesson }) {
  const { t, fmt, locale } = useApp();
  const [search] = useSearchParams();
  const wanted = search.get('part');
  const study = useStudy();
  const record = study.lesson[lesson.id] ?? {};
  const [sheet, setSheet] = useState(null);
  const [resumed, setResumed] = useState(false);
  const done = isDone(study, lesson.id);
  const parts = lesson.parts;
  const cards = book.cards.filter((card) => card.lesson_id === lesson.id).map((card) => card.id);
  const structured = parts.some((part) => blocksOf(part.blocks).length > 0);
  const titleOf = useCallback((part) => part.heading?.trim() || nameFrom(PART_ROLES, part.role, locale), [locale]);
  const pages = useCallback((from, to) => (!Number.isFinite(from) ? '' : !Number.isFinite(to) || to === from ? t('subjectLessonPage', { page: fmt.integer(from) }) : t('subjectLessonRange', { start: fmt.integer(from), end: fmt.integer(to) })), [t, fmt]);

  // The place found on opening is what "continue" offers; reading on must not move it.
  const [before, setBefore] = useState(null);
  const asked = useRef(false);
  useEffect(() => { if (study.ready && !asked.current) { asked.current = true; setBefore(record.place ?? null); } }, [study.ready, record.place]);

  // After the page has gone back to its top, as it does on every new screen.
  useEffect(() => {
    if (!wanted) return undefined;
    const frame = requestAnimationFrame(() => goTo(wanted));
    return () => cancelAnimationFrame(frame);
  }, [wanted]);

  useEffect(() => {
    let timer;
    let moved = false;
    const look = () => {
      clearTimeout(timer);
      timer = setTimeout(() => {
        // Opening a lesson puts it at its top; that is not reading, and must not lose the place.
        if (!moved && window.scrollY < 8) return;
        moved = true;
        const here = structured ? parts.reduce((found, part) => ((partNode(part.id)?.getBoundingClientRect().top ?? Infinity) <= 160 ? part : found), parts[0]) : null;
        savePlace(lesson.id, { part: here?.id ?? PLAIN, ratio: howFar(), revision: lesson.revision, label: here ? titleOf(here) : '' }).catch(() => {});
      }, 600);
    };
    window.addEventListener('scroll', look, { passive: true });
    return () => { clearTimeout(timer); window.removeEventListener('scroll', look); };
  }, [lesson, parts, structured, titleOf]);

  const offer = before && !resumed && !wanted && (structured ? true : before.part === PLAIN && before.ratio > 0.02);
  function resume() {
    setResumed(true);
    if (structured) goTo(before.part); else scrollTo(before.ratio * (document.documentElement.scrollHeight - window.innerHeight));
  }
  async function finish() {
    try { await setLessonDone(lesson.id, !done); snack(t(done ? 'readerIncompleteSnack' : 'readerCompletedSnack')); } catch { snack(t('readerCompleteFailed')); }
  }
  const marks = record.marks ?? [];
  const mark = useCallback((part, on) => {
    setMark(lesson.id, { part: part.id, revision: lesson.revision, label: titleOf(part), at: Date.now() }, on)
      .then(() => snack(t(on ? 'readerBookmarkAdded' : 'readerBookmarkRemoved')), () => snack(t('readerBookmarkFailed')));
  }, [lesson, titleOf, t]);
  const at = unit.lessons.indexOf(lesson);
  // Going on replaces this page, so back always returns to the contents.
  const way = (step) => { const other = unit.lessons[at + step]; return other ? { to: `/subjects/${book.id}/lessons/${other.id}`, replace: true } : { disabled: true }; };
  return (
    <Page title={unit.name || book.name} back={`/subjects/${book.id}`} actions={(
      <>
        {(structured || lesson.content.trim()) && <IconButton icon="search_rounded" label={t('readerSearchHint')} onClick={() => setSheet('search')} />}
        <IconButton icon="bookmarks_outlined" label={t('readerBookmarks')} onClick={() => setSheet('marks')} />
      </>
    )}>
      <article className="lesson">
        <p className="t-label-medium muted" dir="auto">{[book.year && fmt.shape(book.year), unit.name].filter(Boolean).join(' · ')}</p>
        <ContentText as="h2" className="t-headline-small follow">{lesson.title}</ContentText>
        {lesson.pages && <p><span className="page-pill t-label-medium">{pages(lesson.pages.from, lesson.pages.to)}</span></p>}
        {offer && <Resume place={before} lesson={lesson} structured={structured} titleOf={titleOf} onResume={resume} onClose={() => setResumed(true)} />}
        {structured ? (
          <FiguresProvider figures={book.figures}>
            {wanted && !parts.some((part) => part.id === wanted) && <div className="part-missing" role="status"><span className="error-text"><Icon name="info_outline_rounded" /></span><span className="grow t-body-small">{t('lessonPartMissing')}</span><Button variant="text" onClick={() => goTo(parts[0].id)}>{t('lessonContents')}</Button></div>}
            {parts.length > 2 && <Contents parts={parts} titleOf={titleOf} pages={pages} />}
            {parts.map((part) => <Part key={part.id} part={part} role={nameFrom(PART_ROLES, part.role, locale)} range={pages(part.page_start, part.page_end)} marked={marks.some((item) => item.part === part.id)} onMark={mark} />)}
          </FiguresProvider>
        ) : lesson.content.trim() ? <FiguresProvider figures={book.figures}><Rich value={lesson.content} className={containsArabic(lesson.content) ? 'reading' : 'reading-latin'} /></FiguresProvider>
          : <Card><p className="t-title-small">{t('readerMissingTitle')}</p><p className="t-body-medium muted">{t('readerMissingWeb')}</p></Card>}
      </article>
      <div className="stack stretch gap-sm lesson-end">
        <Button variant="outlined" icon={done ? 'check_circle_rounded' : 'check_circle_outline_rounded'} aria-pressed={done} disabled={!study.ready} onClick={finish}>{t(done ? 'readerIncomplete' : 'readerComplete')}</Button>
        {lesson.exercises > 0 && <PracticeTile count={lesson.exercises} to={`/subjects/${book.id}/lessons/${lesson.id}/exercises`} />}
        {cards.length > 0 && <CardsTile count={cards.length} due={bookStats(study, { cards }).due} to={`/subjects/${book.id}/lessons/${lesson.id}/cards`} />}
        <nav className="lesson-nav" aria-label={t('lessonContents')}>
          <Button variant="outlined" iconSize={18} icon="arrow_back_rounded" {...way(-1)}>{t('readerPrevious')}</Button>
          <Button variant="outlined" iconSize={18} icon="arrow_forward_rounded" className="icon-last" {...way(1)}>{t('readerNext')}</Button>
        </nav>
      </div>
      {sheet === 'search' && <SearchSheet lesson={lesson} titleOf={titleOf} onClose={() => setSheet(null)} onGo={(part) => { setSheet(null); requestAnimationFrame(() => (part ? goTo(part) : scrollTo(0))); }} />}
      {sheet === 'marks' && <MarksSheet marks={marks} parts={parts} titleOf={titleOf} onClose={() => setSheet(null)} onRemove={(item) => mark({ id: item.part, heading: item.label }, false)} onGo={(part) => { setSheet(null); requestAnimationFrame(() => goTo(part)); }} />}
    </Page>
  );
}

const Part = memo(function Part({ part, role, range, marked, onMark }) {
  const { t } = useApp();
  return (
    <section id={`part-${part.id}`} className="lesson-part">
      <div className="row part-head">
        <span className="role-pill t-label-small">{role}</span>{range && <span className="t-label-small muted">{range}</span>}<span className="grow" />
        <IconButton icon={marked ? 'bookmark_rounded' : 'bookmark_outline_rounded'} size={20} label={t(marked ? 'readerBookmarkRemove' : 'readerBookmarkAdd')} aria-pressed={marked} className={`icon-btn ${marked ? 'ink-primary' : 'muted'}`} onClick={() => onMark(part, !marked)} />
      </div>
      {part.heading?.trim() && <ContentText as="h3" className="t-title-medium part-title follow">{part.heading.trim()}</ContentText>}
      <Blocks blocks={part.blocks} />
    </section>
  );
});

/** From reading to the book's own exercises. They are marked by the server, so they need a connection. */
function PracticeTile({ count, to }) {
  const { t } = useApp();
  const online = useOnline();
  const inside = (
    <>
      <Icon name="edit_note_rounded" />
      <span className="grow"><span className="t-title-small">{t('lessonPracticeOpen')}</span><span className="t-body-small">{online ? `${t('lessonPracticeCount', { count })} · ${t('lessonPracticeHint')}` : t('lessonPracticeOffline')}</span></span>
      <Chevron />
    </>
  );
  return online ? <Link className="card study-tile" to={to}>{inside}</Link> : <div className="card study-tile off" aria-disabled="true">{inside}</div>;
}

/** The lesson's cards are already in this browser, so they need no connection. */
function CardsTile({ count, due, to }) {
  const { t } = useApp();
  return (
    <Link className="card study-tile cards" to={to}>
      <Icon name="style_outlined" />
      <span className="grow"><span className="t-title-small">{t('lessonCardsPractice', { count })}</span><span className="t-body-small">{due > 0 ? t('lessonCardsDue', { count: due }) : t('lessonCardsAllNote')}</span></span>
      <Chevron />
    </Link>
  );
}

function Resume({ place, lesson, structured, titleOf, onResume, onClose }) {
  const { t } = useApp();
  const part = lesson.parts.find((item) => item.id === place.part);
  const found = Boolean(part) || !structured;
  const message = !found ? t('readerResumeMissing') : place.revision !== lesson.revision ? t('readerResumeChanged') : part ? titleOf(part) : '';
  return (
    <div className="resume-line" role="status">
      <span className="ink-primary"><Icon name="bookmark_outline_rounded" size={18} /></span>
      <div className="grow"><p className="t-label-medium ink-primary strong">{t('readerResume')}</p>{message && <p className="t-body-small muted" dir="auto">{message}</p>}</div>
      {found && <Button variant="text" onClick={onResume}>{t('readerResumeAction')}</Button>}
      <IconButton icon="close_rounded" size={18} label={t('readerLocationDismiss')} onClick={onClose} />
    </div>
  );
}

function Contents({ parts, titleOf, pages }) {
  const { t, fmt } = useApp();
  return (
    <details className="card contents-card">
      <summary><Icon name="toc_rounded" /><span className="grow t-body-large">{t('lessonContents')}</span><Icon name="expand_more_rounded" className="turner" /></summary>
      <ol>
        {parts.map((part, at) => (
          <li key={part.id}><button type="button" onClick={() => goTo(part.id)}><span className="t-label-medium muted">{fmt.integer(at + 1)}</span><span className="grow"><ContentText className="t-body-large two-lines">{titleOf(part)}</ContentText>{part.page_start && <span className="t-label-small muted">{pages(part.page_start, part.page_end)}</span>}</span></button></li>
        ))}
      </ol>
    </details>
  );
}

function SearchSheet({ lesson, titleOf, onGo, onClose }) {
  const { t } = useApp();
  const [typed, setTyped] = useState('');
  const [query, setQuery] = useState('');
  useEffect(() => { const timer = setTimeout(() => setQuery(typed), 350); return () => clearTimeout(timer); }, [typed]);
  const hits = useMemo(() => searchLesson(lesson, query, titleOf), [lesson, query, titleOf]);
  return (
    <Sheet title={t('readerSearchHint')} onClose={onClose} className="tall-sheet">
      <TextField label={t('readerSearchHint')} value={typed} onChange={setTyped} type="search" data-autofocus suffix={typed && <IconButton icon="clear_rounded" label={t('clearSearch')} onClick={() => { setTyped(''); setQuery(''); }} />} />
      {query.trim() && (hits.length === 0 ? <p className="t-body-medium muted center" role="status" style={{ paddingBlock: 'var(--space-xl)' }}>{t('readerSearchEmpty')}</p> : (
        <ul className="hits">{hits.map((hit, at) => <li key={at}><button type="button" className="tile" onClick={() => onGo(hit.part)}><Icon name="short_text_rounded" /><span className="grow"><span className="t-body-large one-line" style={{ display: 'block' }} dir="auto">{hit.title}</span><span className="t-body-small muted two-lines" dir="auto">{hit.snippet}</span></span></button></li>)}</ul>
      ))}
    </Sheet>
  );
}

function MarksSheet({ marks, parts, titleOf, onGo, onRemove, onClose }) {
  const { t } = useApp();
  return (
    <Sheet title={t('readerBookmarks')} onClose={onClose}>
      {marks.length === 0 ? <p className="t-body-medium muted" tabIndex={0}>{t('readerBookmarksEmpty')}</p> : (
        <ul>
          {marks.map((mark) => {
            const part = parts.find((item) => item.id === mark.part);
            return (
              <li key={mark.part} className="row mark-row">
                <button type="button" className="tile grow" disabled={!part} onClick={() => onGo(mark.part)}><span className={part ? 'ink-primary' : 'muted'}><Icon name={part ? 'bookmark_rounded' : 'bookmark_remove_outlined'} /></span><span className="grow"><span className="t-body-large two-lines" dir="auto">{part ? titleOf(part) : mark.label || mark.part}</span>{!part && <span className="t-label-small error-text">{t('readerBookmarkMissingSection')}</span>}</span></button>
                <IconButton icon="delete_outline_rounded" label={t('readerBookmarkRemove')} onClick={() => onRemove(mark)} />
              </li>
            );
          })}
        </ul>
      )}
    </Sheet>
  );
}
