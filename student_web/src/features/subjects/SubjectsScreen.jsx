import { useState } from 'react';
import { failureMessage } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Icon, IconButton, snack } from '../../ui/index.jsx';
import { BookCover, LibraryPage, LibrarySearch, Plank, SectionRule, TopAction, bookFamily } from '../../ui/manuscript.jsx';
import { useSession } from '../auth/session.js';
import { classLabel } from '../profile/labels.js';
import { useLibrary } from './library.js';

/** Lessons are still read in the phone app, so a book says so instead of opening. */
export function Book({ book, status }) {
  const { t } = useApp();
  const lessons = t('subjectsLessonCount', { count: book.lessons });
  return (
    <button type="button" className="book-button" aria-label={`${book.name}${t('listComma')} ${lessons}`} onClick={() => snack(t('lessonsOnPhone'))}>
      <BookCover family={bookFamily(book.id, book.family)} title={book.name} status={status && lessons} />
    </button>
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

export function SubjectsScreen() {
  const { t } = useApp();
  const { profile } = useSession();
  const { books, checking, failure, refresh } = useLibrary();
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
          {visible.length === 0 && <p className="m-label center" style={{ paddingBlock: 40 }}>{t('subjectsNoMatches')}</p>}
          {levels.map((level, index) => {
            const shelf = visible.filter((book) => book.classLevel === level);
            const label = classLabel(t, level);
            return (
              <section key={level} style={{ paddingBlockStart: index ? 26 : 2 }}>
                <SectionRule title={label ? t('shelfOf', { level: label }) : t('navSubjects')} meta={t('subjectsCount', { count: shelf.length })} />
                <ul className="shelf-grid" style={{ paddingBlockStart: 16 }}>
                  {shelf.map((book) => (
                    <li key={book.id} className="shelf-book">
                      <Book book={book} />
                      <div style={{ paddingBlock: '6px 10px' }}><Plank /></div>
                      <p className="m-meta">{t('bookMeta', { books: 1, lessons: book.lessons })}</p>
                    </li>
                  ))}
                </ul>
              </section>
            );
          })}
          <PhoneNote />
        </>
      ) : checking && !failure ? <ShelfSkeleton /> : (
        <div className="stack stretch center" style={{ paddingBlockStart: 12 }}>
          <span className="gold-deep" style={{ display: 'grid', placeItems: 'center', paddingBlockEnd: 18 }}><Icon name="auto_stories_outlined" size={44} /></span>
          <Plank /><div style={{ height: 10 }} /><Plank />
          <h2 className="m-screen-title" style={{ paddingBlock: '24px 8px' }}>{t(failure ? 'subjectsSyncFailedTitle' : 'subjectsEmpty')}</h2>
          <p className="m-label" style={{ fontWeight: 400, lineHeight: 1.6, paddingBlockEnd: 20 }}>{failure ? <>{t('subjectsSyncFailedHint')} {failureMessage(t, failure)}</> : t('subjectsEmptyWeb')}</p>
          <Button icon="refresh_rounded" loading={checking} onClick={refresh}>{t(failure ? 'retry' : 'subjectsRefresh')}</Button>
          <PhoneNote />
        </div>
      )}
    </LibraryPage>
  );
}

const PhoneNote = () => {
  const { t } = useApp();
  return <p className="quiet-line" style={{ paddingBlockStart: 24, alignItems: 'flex-start', textAlign: 'start' }}><Icon name="smartphone_outlined" size={14} /><span>{t('lessonsOnPhone')}</span></p>;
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
