import { useEffect, useId, useRef, useState } from 'react';
import { useParams } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Button, Card, ContentText, EmptyView, ErrorView, Icon, Page, Spinner, snack, useBack } from '../../ui/index.jsx';
import { FiguresProvider } from '../content/RichText.jsx';
import { BookGate } from '../subjects/SubjectScreen.jsx';
import { Blocks } from '../subjects/content/Blocks.jsx';
import { lessonsOf, useBook, useBooks, useLibrary } from '../subjects/library.js';
import { CardChanged, cardState, queueOf, rateCard } from '../subjects/study.js';
import { ROUND_SIZE, faceOf, scopeOf, useRound } from './cards.js';
import { Finished, RatingGrid } from './parts.jsx';

const Wait = () => { const { t } = useApp(); return <div className="wait"><Spinner large label={t('loading')} /></div>; };

/** Cards due and new, twenty at a time: from one subject, or from all of them. */
export function StudyScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const state = useBook(id);
  return <Page title={state.book?.name ?? t('studyTitle')} back={`/subjects/${id}`}><BookGate state={state}>{(book) => <SubjectRound key={id} book={book} />}</BookGate></Page>;
}

function SubjectRound({ book }) {
  const { t } = useApp();
  const ids = book.cards.map((card) => card.id);
  const round = useRound(scopeOf.book(book.id), { ready: true, has: (id) => ids.includes(id), queue: (study) => queueOf(study, ids).now.slice(0, ROUND_SIZE) });
  return <Round {...round} scope={scopeOf.book(book.id)} books={[book]} home={`/subjects/${book.id}`} empty={<Button icon="style_outlined" to={`/subjects/${book.id}/cards`}>{t('cardsManage')}</Button>} />;
}

export function StudyAllScreen() {
  const { t } = useApp();
  const { books, index, checking, failure, refresh } = useLibrary();
  const owner = new Map(Object.entries(index ?? {}).flatMap(([book, ids]) => ids.cards.map((card) => [card, book])));
  // In the shelf's order, whatever order the counts were kept in.
  const ids = (books ?? []).flatMap((book) => index?.[book.id]?.cards ?? []);
  const round = useRound(scopeOf.all, { ready: Boolean(index && books), has: (id) => owner.has(id), queue: (study) => queueOf(study, ids).now.slice(0, ROUND_SIZE) });
  const needed = useBooks([...new Set((round.round?.queue ?? []).map((id) => owner.get(id)).filter(Boolean))]);
  return (
    <Page title={t('studyAllTitle')} back="/subjects">
      {!index && failure && !checking ? <ErrorView failure={failure} onRetry={refresh} />
        : round.round && needed ? <Round {...round} scope={scopeOf.all} books={needed} home="/subjects" /> : <Wait />}
    </Page>
  );
}

function Round({ study, round, at, cardId, scope, books, home, empty }) {
  const { t } = useApp();
  const goBack = useBack(home);
  if (!round) return <Wait />;
  const book = books.find((item) => item.cards.some((card) => card.id === cardId));
  const card = book?.cards.find((item) => item.id === cardId);
  if (card) return <StudyCard key={`${round.id}:${at}`} first={at === 0} book={book} card={card} state={cardState(study, cardId)} round={round} at={at} scope={scope} />;
  const again = round.ratings.filter((item) => item.grade === 'again').length;
  if (!round.ratings.length) return <><EmptyView title={t('studyEmpty')} message={t('studyEmptyHint')} icon="task_alt_rounded" />{empty}</>;
  return (
    <div className="round-end stack stretch center">
      <Finished title={t('studySummaryTitle')}>
        <p className="t-title-medium">{t('studyReviewedLine', { count: round.ratings.length })}</p>
        {again > 0 && <p className="t-body-medium muted">{t('studyAgainLine', { count: again })}</p>}
      </Finished>
      <Button icon="check_rounded" onClick={goBack}>{t('done')}</Button>
    </div>
  );
}

/** Rates a card, and says plainly when it could not be kept. */
export function useRating({ scope, at, state, onChanged }) {
  const { t } = useApp();
  // The state the student was shown: a rating made against another one is refused.
  const [seen, setSeen] = useState(state.rev);
  return (grade) => rateCard(scope, at, grade, seen).catch((error) => {
    if (!(error instanceof CardChanged)) { snack(t('errorStudyStorage')); return; }
    setSeen(state.rev);
    onChanged();
    snack(t('studyCardChanged'));
  });
}

function StudyCard({ book, card, state, round, at, scope, first }) {
  const { t } = useApp();
  const [shown, setShown] = useState(false);
  const [hinted, setHinted] = useState(false);
  const rate = useRating({ scope, at, state, onChanged: () => setShown(false) });
  const hint = faceOf(card, 'hint');
  const lesson = lessonsOf(book).find((item) => item.id === card.lesson_id);
  const question = useRef(null);
  const answer = useRef(null);
  // The button just pressed is gone, so reading goes on from the new words.
  useEffect(() => { if (shown) answer.current?.focus({ preventScroll: true }); else if (!first) { question.current?.focus({ preventScroll: true }); window.scrollTo(0, 0); } }, [shown, first]);
  return (
    <FiguresProvider figures={book.figures}>
      <div className="row round-line"><span className="grow t-label-medium muted">{t('studyProgress', { done: at + 1, total: round.queue.length })}</span><span className="t-label-small muted">{t('cardManagedBadge')}</span></div>
      <div className="bar study-bar" aria-hidden="true"><span style={{ width: `${(at / round.queue.length) * 100}%` }} /></div>
      <Card className="stack stretch study-card">
        <div ref={question} tabIndex={-1}><Blocks blocks={faceOf(card, 'front')} compact /></div>
        {hinted && hint.length > 0 && <div className="next-side"><p className="t-label-small muted">{t('studyHintTitle')}</p><Blocks blocks={hint} compact /></div>}
        {shown && (
          <div className="next-side" ref={answer} tabIndex={-1} aria-label={t('lessonCardsAnswer')} role="group">
            <Blocks blocks={faceOf(card, 'back')} compact />
            {lesson && <div><Button variant="text" icon="article_outlined" iconSize={18} to={`/subjects/${book.id}/lessons/${lesson.id}`}><ContentText className="one-line">{lesson.title}</ContentText></Button></div>}
          </div>
        )}
      </Card>
      {shown ? (
        <>
          <RatingGrid state={state} onRate={rate} />
          {card.source_refs?.length > 0 && <Sources refs={card.source_refs} book={book} />}
        </>
      ) : (
        <div className="stack stretch gap-xs">
          {hint.length > 0 && <Button variant="outlined" icon={hinted ? 'lightbulb_rounded' : 'lightbulb_outline_rounded'} iconSize={18} aria-pressed={hinted} onClick={() => setHinted(!hinted)}>{t(hinted ? 'studyHideHint' : 'studyShowHint')}</Button>}
          <Button icon="visibility_outlined" onClick={() => setShown(true)}>{t('studyShowAnswer')}</Button>
        </div>
      )}
    </FiguresProvider>
  );
}

const ORIGINS = { admin_library: 'sourceOriginAdmin', private_material: 'sourceOriginPrivate', manual_attribution: 'sourceOriginManual' };

function Sources({ refs, book }) {
  const { t, fmt } = useApp();
  const title = useId();
  const lessons = lessonsOf(book);
  const pages = (from, to) => (!Number.isFinite(from) ? '' : !Number.isFinite(to) || to === from ? t('subjectLessonPage', { page: fmt.integer(from) }) : t('subjectLessonRange', { start: fmt.integer(from), end: fmt.integer(to) }));
  return (
    <Card className="sources">
      <h2 id={title} className="row t-title-small" style={{ gap: 'var(--space-xs)' }}><span className="muted"><Icon name="menu_book_outlined" size={18} /></span>{t('studySources')}</h2>
      <ul aria-labelledby={title}>
        {refs.map((ref, at) => {
          const lesson = lessons.find((item) => item.id === ref.lesson_id);
          const part = lesson?.parts.some((item) => item.id === ref.part_id) ? `?part=${encodeURIComponent(ref.part_id)}` : '';
          return (
            <li key={at}>
              <span className="row wrap" style={{ gap: 'var(--space-xs)' }}><span className="soft-pill t-label-small">{ORIGINS[ref.origin] ? t(ORIGINS[ref.origin]) : ref.origin}</span><span className="t-label-small muted">{pages(ref.page_start, ref.page_end)}</span></span>
              {ref.quote?.trim() && <ContentText as="p" className="t-body-small muted quote-line">{ref.quote.trim()}</ContentText>}
              {ref.lesson_id && !lesson && <p className="t-body-small muted">{t('studySourceMissing')}</p>}
              {lesson && ref.lesson_revision > 0 && lesson.revision > 0 && ref.lesson_revision !== lesson.revision && <p className="t-body-small muted">{t('studySourceChanged')}</p>}
              {lesson && <Button variant="text" icon="open_in_new_rounded" iconSize={16} to={`/subjects/${book.id}/lessons/${lesson.id}${part}`}>{t('studySourceOpen')}</Button>}
            </li>
          );
        })}
      </ul>
    </Card>
  );
}
