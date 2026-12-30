import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { EmptyView, ErrorView, Button, Icon, Spinner } from '../../ui/index.jsx';
import { BookCover, GoldProgress, LibraryEmpty, LibraryPage, SectionRule, TopAction, bookFamily } from '../../ui/manuscript.jsx';
import { classLabel, streamLabel } from '../profile/labels.js';
import { DownloadsSheet } from './DownloadsSheet.jsx';
import { lessonsOf, useBook } from './library.js';
import { bookStats, isDone, useStudy } from './study.js';

/** What to show while a book is opened, or when it can't be. */
export function BookGate({ state, children }) {
  const { t } = useApp();
  if (state.status === 'loading') return <div style={{ display: 'grid', placeItems: 'center', minHeight: '40dvh' }}><Spinner large label={t('loading')} /></div>;
  if (state.status === 'failed') return <ErrorView failure={state.failure} onRetry={state.refresh} />;
  if (state.status === 'missing') return <EmptyView title={t('errorTitle')} message={t('errorStudyNotFound')} icon="error_outline_filled"><Button wide={false} to="/subjects">{t('subjectBack')}</Button></EmptyView>;
  return children(state.book);
}

export function SubjectScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const state = useBook(id);
  const [downloads, setDownloads] = useState(false);
  return (
    <LibraryPage back="/subjects" title={state.book?.name ?? ''} name={state.book?.name ?? t('subject')} fadeTitle className="subject-page"
      actions={state.book && <TopAction icon="download_for_offline_outlined" label={t('downloadsTitle')} onClick={() => setDownloads(true)} />}>
      <BookGate state={state}>{(book) => <Subject book={book} />}</BookGate>
      {downloads && <DownloadsSheet subjectId={id} onClose={() => setDownloads(false)} />}
    </LibraryPage>
  );
}

function Subject({ book }) {
  const { t, fmt } = useApp();
  const study = useStudy();
  const lessons = lessonsOf(book);
  const { done, progress, due } = bookStats(study, { lessons: lessons.map((lesson) => lesson.id), cards: book.cards.map((card) => card.id) });
  const current = lessons.find((lesson) => !isDone(study, lesson.id)) ?? null;
  const percent = fmt.integer(Math.round(progress * 100));
  const about = [classLabel(t, book.classLevel), streamLabel(t, book.stream)].filter(Boolean).join(' · ');
  return (
    <>
      <header className="subject-head">
        <BookCover family={bookFamily(book.id, book.family)} />
        <div className="grow">
          <h2 className="m-display-title two-lines" dir="auto">{book.name}</h2>
          {about && <p className="m-meta">{about}</p>}
          <p className="m-meta">{t('bookMeta', { books: 1, lessons: lessons.length })} · {t('lessonsCompleted', { count: done })}</p>
          {lessons.length > 0 && <div className="row" style={{ gap: 6, paddingBlockStart: 6 }} role="img" aria-label={t('completedPercent', { count: percent })}><span className="grow"><GoldProgress value={progress} /></span><span className="percent">{t('percentOf', { percent })}</span></div>}
        </div>
      </header>
      {current && <Link className="continue-btn" to={`/subjects/${book.id}/lessons/${current.id}`}><span className="gold"><Icon name="play_arrow_rounded" size={20} /></span><span className="one-line">{t('continueLesson', { title: current.title })}</span></Link>}
      {!current && book.cards.length > 0 && <Link className="continue-btn" to={`/subjects/${book.id}/study`}><span className="gold"><Icon name="play_arrow_rounded" size={20} /></span><span className="one-line">{t('startStudy')}</span></Link>}
      <nav className="lib-chips" aria-label={book.name}>
        <Link className="lib-chip" to={`/subjects/${book.id}/cards`}><span><Icon name="style_outlined" size={15} />{t('cardsShort')}{due > 0 && ` · ${fmt.integer(due)}`}</span></Link>
        <Link className="lib-chip" to={`/activities?subject=${encodeURIComponent(book.id)}`}><span><Icon name="widgets_outlined" size={15} />{t('activitiesShort')}</span></Link>
      </nav>
      <div style={{ paddingBlock: '14px 6px' }}><SectionRule title={t('contents')} /></div>
      {book.units.length === 0 ? <LibraryEmpty icon="auto_stories_outlined" title={t('subjectNoBooks')} body={t('subjectNoBooksHint')} /> : (
        <>
          <div className="toc-book"><span className="m-toc-numeral">{fmt.integer(1)}</span><h3 className="m-item-title grow" dir="auto">{fmt.shape(book.year || book.name)}</h3><span className="m-meta">{fmt.integer(done)} / {fmt.integer(lessons.length)}</span></div>
          {book.units.map((unit, at) => <Unit key={unit.id} book={book} unit={unit} current={current} study={study} first={at === 0} />)}
        </>
      )}
    </>
  );
}

function Unit({ book, unit, current, study, first }) {
  const { t, fmt } = useApp();
  const [open, setOpen] = useState(() => (current ? unit.lessons.some((lesson) => lesson.id === current.id) : first));
  const page = unit.lessons.find((lesson) => lesson.pages)?.pages.from;
  return (
    <section>
      <h4><button type="button" className="toc-unit" aria-expanded={open} onClick={() => setOpen(!open)}><span className="toc-title" dir="auto">{unit.name}</span><span className="leader" />{page && <span className="m-meta">{t('pageShort', { n: fmt.integer(page) })}</span>}<Icon name="expand_more_rounded" size={24} /></button></h4>
      {open && <ul>{unit.lessons.map((lesson) => <li key={lesson.id}><LessonRow book={book} lesson={lesson} done={isDone(study, lesson.id)} current={lesson.id === current?.id} /></li>)}</ul>}
    </section>
  );
}

function LessonRow({ book, lesson, done, current }) {
  const { t, fmt } = useApp();
  const page = lesson.pages && fmt.integer(lesson.pages.from);
  const said = [lesson.title, page && t('subjectLessonPage', { page }), t(done ? 'subjectLessonComplete' : current ? 'lessonStatusCurrent' : 'lessonNotStarted')].filter(Boolean).join(`${t('listComma')} `);
  return (
    <Link className={`toc-lesson ${current ? 'current' : ''}`} to={`/subjects/${book.id}/lessons/${lesson.id}`} aria-label={said}>
      <span className={done ? 'done' : current ? 'accent-ink' : 'open'}><Icon name={done ? 'check_circle_rounded' : current ? 'bookmark_rounded' : 'circle_outlined'} size={16} /></span>
      <span className="toc-title" dir="auto">{lesson.title}</span><span className="leader" />
      {lesson.exercises > 0 && <span className="muted-ink"><Icon name="edit_note_rounded" size={14} /></span>}
      {current ? <span className="resume-word">{t('lessonCurrent')}</span> : page && <span className="m-meta">{t('pageShort', { n: page })}</span>}
    </Link>
  );
}
