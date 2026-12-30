import { useState } from 'react';
import { Link } from 'react-router-dom';
import { failureMessage } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Icon, IconButton } from '../../ui/index.jsx';
import { BookCover, GoldProgress, LibraryPage, LibrarySearch, Plank, SectionRule, TopAction, bookFamily } from '../../ui/manuscript.jsx';
import { useSession } from '../auth/session.js';
import { classLabel } from '../profile/labels.js';
import { useLibrary } from './library.js';
import { bookStats, useStudy } from './study.js';

/** What a book's cover and its voice label say about how far the student is. */
export function useProgress() {
  const { t, fmt } = useApp();
  const { index } = useLibrary();
  const study = useStudy();
  return (book) => {
    const stats = index?.[book.id] ? bookStats(study, index[book.id]) : { lessons: book.lessons, done: 0, progress: 0, cards: 0, due: 0, fresh: 0 };
    const percent = fmt.integer(Math.round(stats.progress * 100));
    const said = [book.name, t('subjectsLessonCount', { count: stats.lessons }), stats.lessons > 0 && t('completedPercent', { count: percent }), stats.due > 0 && t('dueShort', { count: stats.due })].filter(Boolean).join(t('listComma') + ' ');
    return { ...stats, percent, said };
  };
}

/** A book on the home shelf: its cover says how much of it is read. */
export function ShelfBook({ book }) {
  const { t, fmt } = useApp();
  const stats = useProgress()(book);
  return (
    <Link className="book-button" to={`/subjects/${book.id}`} aria-label={stats.said}>
      <BookCover family={bookFamily(book.id, book.family)} title={book.name} progress={stats.lessons > 0 ? stats.progress : undefined}
        status={stats.due > 0 ? t('homeBookDue', { count: stats.due }) : stats.lessons > 0 ? t('homeBookLessons', { done: fmt.integer(stats.done), total: fmt.integer(stats.lessons) }) : t('subjectsLessonCount', { count: 0 })} />
    </Link>
  );
}

/** One quiet line: this copy may be old, and trying again is one tap away. */
export function StaleLine({ failure, onRetry, busy }) {
  const { t } = useApp();
  return (
    <div className="quiet-line" role="status">
      <Icon name="cloud_off_outlined" size={14} />
      <span className="grow">{t('subjectsSyncStale')} <span style={{ color: 'var(--ms-ink-faint)' }}>{failureMessage(t, failure)}</span></span>
      <IconButton icon="refresh_rounded" size={20} label={t('retry')} disabled={busy} onClick={onRetry} />
    </div>
  );
}

/** What waits to be reviewed over the whole shelf. New cards are named only when none is due. */
function ReviewRibbon({ books, progress }) {
  const { t } = useApp();
  const waiting = books.map(progress).filter((stats) => stats.due > 0 || stats.fresh > 0);
  if (!waiting.length) return null;
  const sum = (key) => waiting.reduce((total, stats) => total + stats[key], 0);
  return (
    <div className="review-ribbon">
      <span className="ribbon-mark"><Icon name="bookmark_rounded" size={16} /></span>
      <span className="grow"><span className="m-item-title two-lines">{sum('due') > 0 ? t('reviewToday', { count: sum('due') }) : t('reviewNew', { count: sum('fresh') })}</span><span className="m-meta">{t('reviewFrom', { count: waiting.length })}</span></span>
      <Link className="ribbon-go m-label" to="/subjects/study">{t('reviewAction')}</Link>
    </div>
  );
}

export function SubjectsScreen() {
  const { t } = useApp();
  const { profile } = useSession();
  const { books, checking, failure, refresh } = useLibrary();
  const progress = useProgress();
  const [query, setQuery] = useState(null);
  const own = String(profile?.class_level ?? '').replace('secondary_', '') || '1';
  const wanted = (query ?? '').trim().toLowerCase();
  const visible = (books ?? []).filter((book) => book.name.toLowerCase().includes(wanted));
  const levels = [...new Set(visible.map((book) => book.classLevel))].sort((a, b) => (b === own) - (a === own) || a.localeCompare(b));
  const search = query !== null
    ? <TopAction icon="close_rounded" label={t('clearSearch')} onClick={() => setQuery(null)} />
    : books?.length >= 6 && <TopAction icon="search_rounded" label={t('search')} onClick={() => setQuery('')} />;
  return (
    <LibraryPage menu title={t('navSubjects')} actions={search} className="wide-gutter">
      {books?.length ? (
        <>
          {query !== null && <div style={{ paddingBlockEnd: 8 }}><LibrarySearch autoFocus value={query} onChange={setQuery} label={t('search')} /></div>}
          {failure && <StaleLine failure={failure} busy={checking} onRetry={refresh} />}
          <ReviewRibbon books={books} progress={progress} />
          {visible.length === 0 && <div className="center" style={{ paddingBlock: 40, color: 'var(--ms-ink-faint)' }}><Icon name="search_off_rounded" size={32} /><p className="m-label" style={{ paddingBlockStart: 10 }}>{t('subjectsNoMatches')}</p></div>}
          {levels.map((level, index) => {
            const shelf = visible.filter((book) => book.classLevel === level);
            const label = classLabel(t, level);
            return (
              <section key={level} style={{ paddingBlockStart: index ? 26 : 2 }}>
                <SectionRule title={label ? t('shelfOf', { level: label }) : t('navSubjects')} meta={t('subjectsCount', { count: shelf.length })} />
                <ul className="shelf-grid" style={{ paddingBlockStart: 16 }}>
                  {shelf.map((book) => {
                    const stats = progress(book);
                    return (
                      <li key={book.id}>
                        <Link className="shelf-book" to={`/subjects/${book.id}`} aria-label={stats.said}>
                          <BookCover family={bookFamily(book.id, book.family)} title={book.name} />
                          <span style={{ display: 'block', paddingBlock: '6px 10px' }}><Plank /></span>
                          <span className="m-meta two-lines" style={{ lineHeight: 1.5 }}>{t('bookMeta', { books: 1, lessons: stats.lessons })}{stats.due > 0 && <> · <strong className="accent-ink">{t('dueShort', { count: stats.due })}</strong></>}</span>
                          {stats.lessons > 0 && <span style={{ display: 'block', paddingBlockStart: 6 }}><GoldProgress value={stats.progress} /></span>}
                        </Link>
                      </li>
                    );
                  })}
                </ul>
              </section>
            );
          })}
          <PrivateNote />
        </>
      ) : checking && !failure ? <ShelfSkeleton /> : (
        <div className="stack stretch center" style={{ paddingBlockStart: 12 }}>
          <span className="gold-deep" style={{ display: 'grid', placeItems: 'center', paddingBlockEnd: 18 }}><Icon name="auto_stories_outlined" size={44} /></span>
          <Plank /><div style={{ height: 10 }} /><Plank />
          <h2 className="m-screen-title" style={{ paddingBlock: '24px 8px' }}>{t(failure ? 'subjectsSyncFailedTitle' : 'subjectsEmpty')}</h2>
          <p className="m-label" style={{ fontWeight: 400, lineHeight: 1.6, paddingBlockEnd: 20 }}>{failure ? <>{t('subjectsSyncFailedHint')} {failureMessage(t, failure)}</> : t('subjectsEmptyWeb')}</p>
          <Button icon="refresh_rounded" loading={checking} onClick={refresh}>{t(failure ? 'retry' : 'subjectsRefresh')}</Button>
          <PrivateNote />
        </div>
      )}
    </LibraryPage>
  );
}

const PrivateNote = () => {
  const { t } = useApp();
  return <p className="quiet-line private-note"><Icon name="lock_outline_rounded" size={16} /><span>{t('subjectsPrivateWeb')}</span></p>;
};

function ShelfSkeleton() {
  const { t } = useApp();
  return (
    <div role="status" aria-label={t('loading')}>
      <div className="skeleton" style={{ width: 160, height: 18, marginBlock: '6px 20px' }} />
      <div className="shelf-grid">{[0, 1, 2, 3].map((key) => <div key={key} className="stack gap-xs" style={{ width: 88 }}><div className="skeleton" style={{ height: 128 }} /><Plank /><div className="skeleton" style={{ height: 10 }} /></div>)}</div>
    </div>
  );
}
