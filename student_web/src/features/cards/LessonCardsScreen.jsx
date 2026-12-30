import { useEffect, useRef, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Button, EmptyView, Icon, Page, Spinner, useBack } from '../../ui/index.jsx';
import { useMedia } from '../../ui/useMedia.js';
import { FiguresProvider } from '../content/RichText.jsx';
import { BookGate } from '../subjects/SubjectScreen.jsx';
import { Blocks } from '../subjects/content/Blocks.jsx';
import { lessonsOf, useBook } from '../subjects/library.js';
import { cardState, queueOf, startRound } from '../subjects/study.js';
import { PART_ROLES, nameFrom } from '../subjects/taxonomy.js';
import { faceOf, scopeOf, useRound, waitLabel } from './cards.js';
import { Finished, GRADE_NAMES, RatingGrid } from './parts.jsx';
import { useRating } from './StudyScreen.jsx';
import { isNew, waitAfter } from './srs.js';

/** One lesson's cards as a deck on the meadow: turn a card over, then swipe or press to rate it. */
export function LessonCardsScreen() {
  const { t } = useApp();
  const { id, lessonId } = useParams();
  const state = useBook(id);
  const lesson = state.book && lessonsOf(state.book).find((item) => item.id === lessonId);
  const gate = state.status === 'ready' && !lesson ? { ...state, status: 'missing' } : state;
  return (
    <div className="on-meadow">
      <Page title={lesson?.title ?? t('lessonCardsTitle')} back={`/subjects/${id}/lessons/${lessonId}`}>
        <BookGate state={gate}>{(book) => <FiguresProvider figures={book.figures}><Deck key={lessonId} book={book} lesson={lesson} /></FiguresProvider>}</BookGate>
      </Page>
    </div>
  );
}

function Deck({ book, lesson }) {
  const { t } = useApp();
  const cards = book.cards.filter((card) => card.lesson_id === lesson.id);
  const ids = cards.map((card) => card.id);
  const scope = scopeOf.lesson(lesson.id);
  const { study, round, at, cardId } = useRound(scope, { ready: true, has: (id) => ids.includes(id), queue: (state) => queueOf(state, ids).all });
  if (!round) return <div className="wait"><Spinner large label={t('loading')} /></div>;
  if (cardId) return <Turn key={`${round.id}:${at}`} card={cards.find((card) => card.id === cardId)} state={cardState(study, cardId)} round={round} at={at} scope={scope} />;
  if (!round.ratings.length) return <EmptyView title={t('lessonCardsEmpty')} message={t('lessonCardsEmptyWeb')} icon="style_outlined" />;
  return <End study={study} round={round} cards={cards} lesson={lesson} home={`/subjects/${book.id}/lessons/${lesson.id}`} onRepeat={(missed) => startRound(scope, missed, true).catch(() => {})} />;
}

function Turn({ card, state, round, at, scope }) {
  const { t } = useApp();
  const mouse = useMedia('(hover: hover) and (pointer: fine)');
  const [shown, setShown] = useState(false);
  // A mouse has no swipe of its own, so the buttons are there from the start.
  const [buttons, setButtons] = useState(null);
  const rate = useRating({ scope, at, state, onChanged: () => setShown(false) });
  const open = buttons ?? mouse;
  return (
    <div className="deck-page">
      <div className="row deck-line"><span className="track-pill t-label-medium"><span className="ink-primary"><Icon name="style_outlined" size={15} /></span>{t('studyProgress', { done: at + 1, total: round.queue.length })}</span><span className="track-pill t-label-medium">{t('cardManagedBadge')}</span></div>
      <div className="bar thick deck-bar" aria-hidden="true"><span style={{ width: `${(at / round.queue.length) * 100}%` }} /></div>
      <CardOnDeck card={card} state={state} shown={shown} moved={at > 0 || round.practice} onTurn={() => setShown(true)} onRate={rate} />
      {shown ? (
        <div className="paper-panel stack stretch">
          {round.practice && <p className="t-label-small muted">{t('lessonCardsPracticeOnlyNote')}</p>}
          <p className="t-label-small muted">{t('lessonCardsSwipeHint')}</p>
          <div className="deck-toggle"><Button variant="text" aria-expanded={open} onClick={() => setButtons(!open)}>{t(open ? 'lessonCardsHideButtons' : 'lessonCardsUseButtons')}</Button></div>
          {open && <RatingGrid state={state} onRate={rate} />}
        </div>
      ) : <Button className="turn-button" icon="visibility_outlined" onClick={() => setShown(true)}>{t('studyShowAnswer')}</Button>}
    </div>
  );
}

/** The same ways in both languages: a swipe has no reading direction. */
const WAYS = { good: { icon: 'east_rounded', at: 'right' }, again: { icon: 'west_rounded', at: 'left' }, easy: { icon: 'arrow_upward_rounded', at: 'top' }, hard: { icon: 'arrow_downward_rounded', at: 'bottom' } };
const FAR_ENOUGH = 96;
const NOTICED = 18;
const wayOf = ({ x, y }) => (Math.hypot(x, y) < NOTICED ? null : Math.abs(x) >= Math.abs(y) ? (x > 0 ? 'good' : 'again') : y < 0 ? 'easy' : 'hard');
const near = (value, most) => Math.min(most, Math.max(-most, value));
/** Things inside a card that are dragged or pressed for their own sake. */
function busyWith(target, edge) {
  if (target.closest('a, button, input, select, audio, video, summary')) return true;
  for (let node = target; node && node !== edge; node = node.parentElement) if (node.scrollWidth > node.clientWidth + 1 && /auto|scroll/.test(getComputedStyle(node).overflowX)) return true;
  return false;
}

function CardOnDeck({ card, state, shown, moved, onTurn, onRate }) {
  const { t } = useApp();
  const [drag, setDrag] = useState(null);
  const box = useRef(null);
  const from = useRef(null);
  const way = drag && wayOf(drag);
  // The button that was pressed is gone, so reading goes on from the side now up.
  useEffect(() => { if (shown || moved) box.current?.querySelector(shown ? '.side.back .side-words' : '.side.front .side-words')?.focus({ preventScroll: true }); }, [shown, moved]);

  const start = (event) => {
    if (!shown || !event.isPrimary || event.button > 0 || busyWith(event.target, box.current)) return;
    from.current = { x: event.clientX, y: event.clientY, id: event.pointerId };
  };
  const move = (event) => {
    if (from.current?.id !== event.pointerId) return;
    const next = { x: event.clientX - from.current.x, y: event.clientY - from.current.y };
    if (!drag && Math.hypot(next.x, next.y) < 4) return;
    if (!drag) box.current.setPointerCapture?.(event.pointerId);
    setDrag(next);
  };
  const stop = (event) => {
    if (from.current?.id !== event.pointerId) return;
    from.current = null;
    setDrag(null);
    if (event.type === 'pointerup' && drag && way && Math.max(Math.abs(drag.x), Math.abs(drag.y)) >= FAR_ENOUGH) onRate(way);
  };
  const held = drag && { transition: 'none', transform: `translate(${near(drag.x, 64) * 0.35}px, ${near(drag.y, 64) * 0.35}px) rotate(${near(drag.x / 560, 1) * 2.6}deg)` };
  return (
    <div className="deck">
      <span className="deck-sheet far" /><span className="deck-sheet" />
      <div ref={box} className={`deck-card ${drag ? 'held' : ''}`} style={held || undefined} onDragStart={(event) => event.preventDefault()} onPointerDown={start} onPointerMove={move} onPointerUp={stop} onPointerCancel={stop}>
        <div className={`deck-turn ${shown ? 'turned' : ''}`}>
          <Side card={card} face="front" hidden={shown} onTurn={shown ? undefined : onTurn} />
          {shown && <Side card={card} face="back" />}
        </div>
      </div>
      {drag && <div className="swipe-ways" aria-hidden="true">{Object.entries(WAYS).map(([grade, { icon, at }]) => <span key={grade} className={`grade-${grade} to-${at} t-label-small ${way === grade ? 'on' : ''}`}><Icon name={icon} size={14} />{t(GRADE_NAMES[grade])} · {waitLabel(t, waitAfter(state, grade))}</span>)}</div>}
    </div>
  );
}

function Side({ card, face, hidden, onTurn }) {
  const { t } = useApp();
  const words = useRef(null);
  const [long, setLong] = useState(false);
  const blocks = faceOf(card, face);
  const front = face === 'front';
  // A card longer than its frame scrolls up and down, so only sideways swipes rate it.
  useEffect(() => {
    const node = words.current;
    const look = () => setLong(node.scrollHeight > node.clientHeight + 1);
    look();
    if (typeof ResizeObserver === 'undefined') return undefined;
    const watch = new ResizeObserver(look);
    watch.observe(node);
    if (node.firstElementChild) watch.observe(node.firstElementChild);
    return () => watch.disconnect();
  }, []);
  const plain = blocks.length === 1 && blocks[0].type === 'text';
  return (
    // The whole card can be tapped; the button below it does the same for the keyboard.
    <div className={`side ${face} ${long ? 'long' : ''}`} inert={hidden} aria-hidden={hidden || undefined} title={onTurn && t('lessonCardsFlip')} onClick={onTurn && ((event) => { if (!event.target.closest('a, button, input, audio, video, summary')) onTurn(); })}>
      <span className="side-badge t-title-small"><Icon name={front ? 'help_outline_rounded' : 'check_circle_outline_rounded'} size={19} />{t(front ? 'lessonCardsQuestion' : 'lessonCardsAnswer')}</span>
      <div className="side-paper">
        <span className="side-mark"><Icon name={front ? 'lightbulb_rounded' : 'task_alt_rounded'} size={20} /></span>
        <div ref={words} className={`side-words ${plain ? 'plain' : ''}`} tabIndex={long ? 0 : -1} role="group" aria-label={t(front ? 'lessonCardsQuestion' : 'lessonCardsAnswer')}><div><Blocks blocks={blocks} /></div></div>
      </div>
    </div>
  );
}

function End({ study, round, cards, lesson, home, onRepeat }) {
  const { t, locale } = useApp();
  const goBack = useBack(home);
  const missed = round.ratings.filter((item) => item.grade === 'again' || item.grade === 'hard').map((item) => item.card);
  const waits = cards.map((card) => cardState(study, card.id)).filter((state) => !isNew(state) && state.last !== null).map((state) => state.due - state.last);
  const wait = waits.length ? Math.min(...waits) : null;
  const cited = new Set(cards.filter((card) => missed.includes(card.id)).flatMap((card) => (card.source_refs ?? []).map((ref) => ref.part_id)));
  const parts = lesson.parts.filter((part) => cited.has(part.id));
  return (
    <div className="paper-panel round-end stack stretch center">
      <Finished title={t('lessonCardsFinishTitle')}>
        {round.practice && <p className="t-label-small muted">{t('lessonCardsPracticeOnlyNote')}</p>}
        <p className="t-title-medium">{t('lessonCardsGoodLine', { count: round.ratings.length - missed.length })}</p>
        <p className="t-body-medium muted">{t('lessonCardsMissedLine', { count: missed.length })}</p>
        {wait !== null && <p className="t-body-small muted">{t('lessonCardsNextReview', { when: wait <= 0 ? t('cardDueBadge') : waitLabel(t, wait) })}</p>}
      </Finished>
      {missed.length > 0 && (
        <>
          <div className="missed-parts">
            {parts.length ? <><h3 className="t-title-small">{t('lessonCardsMissedSources')}</h3><div className="row wrap" style={{ gap: 'var(--space-xs)' }}>{parts.map((part) => <Link key={part.id} className="chip t-label-large" dir="auto" to={`${home}?part=${encodeURIComponent(part.id)}`}>{part.heading?.trim() || nameFrom(PART_ROLES, part.role, locale)}</Link>)}</div></>
              : <Button variant="text" icon="article_outlined" iconSize={18} to={home}>{t('lessonCardsOpenLesson')}</Button>}
          </div>
          <Button icon="replay_rounded" onClick={() => onRepeat(missed)}>{t('lessonCardsRepeat')}</Button>
        </>
      )}
      <Button variant="outlined" onClick={goBack}>{t('done')}</Button>
    </div>
  );
}
