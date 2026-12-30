import { useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { Button, Card, ContentText, EmptyView, Icon, IconButton, Page, SelectField, Sheet, TextField } from '../../ui/index.jsx';
import { FiguresProvider } from '../content/RichText.jsx';
import { BookGate } from '../subjects/SubjectScreen.jsx';
import { Blocks } from '../subjects/content/Blocks.jsx';
import { foldText } from '../subjects/content/text.js';
import { lessonsOf, useBook } from '../subjects/library.js';
import { cardState, useStudy } from '../subjects/study.js';
import { CARD_ACTIONS, CARD_FORMATS, CARD_KINDS, nameFrom } from '../subjects/taxonomy.js';
import { faceOf, plainFace, scheduleLabel } from './cards.js';
import { Tag } from './parts.jsx';
import { isDue, isNew } from './srs.js';

/** Every card in one subject, to look through and find. */
export function CardsScreen() {
  const { t } = useApp();
  const navigate = useNavigate();
  const { id } = useParams();
  const state = useBook(id);
  return (
    <Page title={state.book?.name ?? t('cardsTitle')} back={`/subjects/${id}`} actions={state.book?.cards.length > 0 && <IconButton icon="play_arrow_rounded" label={t('studyStart')} onClick={() => navigate(`/subjects/${id}/study`)} />}>
      <BookGate state={state}>{(book) => <FiguresProvider figures={book.figures}><Cards book={book} /></FiguresProvider>}</BookGate>
    </Page>
  );
}

const NONE = { lesson: null, format: null, kind: null };
const NO_LESSON = '-';
const AT_ONCE = 60;

function Cards({ book }) {
  const { t, locale } = useApp();
  const study = useStudy();
  const [query, setQuery] = useState('');
  const [when, setWhen] = useState('all');
  const [picked, setPicked] = useState(NONE);
  const [open, setOpen] = useState(null);
  const [room, setRoom] = useState(AT_ONCE);
  const now = Date.now();
  const titles = new Map(lessonsOf(book).map((lesson) => [lesson.id, lesson.title]));
  const wanted = foldText(query);
  const visible = book.cards.filter((card) => {
    const state = cardState(study, card.id);
    if (when === 'due' ? !isDue(state, now) : when === 'new' && !isNew(state)) return false;
    if (picked.lesson && (card.lesson_id ?? NO_LESSON) !== picked.lesson) return false;
    if (picked.format && card.study_format !== picked.format) return false;
    if (picked.kind && !card.knowledge_kinds?.includes(picked.kind)) return false;
    return !wanted || [plainFace(card, 'front'), plainFace(card, 'back'), plainFace(card, 'hint'), ...(card.tags ?? [])].some((text) => foldText(text).includes(wanted));
  });
  const used = (list) => [...new Set(list.filter(Boolean))];
  const lessons = used(book.cards.map((card) => card.lesson_id));
  const named = (names) => (value) => ({ value, label: nameFrom(names, value, locale) });
  const choices = [
    ['lesson', 'cardsFilterLesson', [...(book.cards.some((card) => !card.lesson_id) ? [{ value: NO_LESSON, label: t('cardsFilterNoLesson') }] : []), ...lessons.map((value) => ({ value, label: titles.get(value) }))]],
    ['format', 'cardsFilterFormat', used(book.cards.map((card) => card.study_format)).sort().map(named(CARD_FORMATS))],
    ['kind', 'cardsFilterKind', used(book.cards.flatMap((card) => card.knowledge_kinds ?? [])).sort().map(named(CARD_KINDS))],
  ];
  const showAll = () => { setQuery(''); setWhen('all'); setPicked(NONE); };
  if (!book.cards.length) return <EmptyView title={t('cardsEmpty')} message={t('cardsEmptyWeb')} icon="style_outlined" />;
  return (
    <div className="stack stretch cards-list">
      <p className="t-body-small muted">{t('cardsSubtitle')}</p>
      <TextField type="search" label={t('cardsSearchHint')} icon="search_rounded" value={query} onChange={setQuery} />
      <div className="row wrap" role="group" aria-label={t('cardsFiltersTitle')} style={{ gap: 'var(--space-xs)' }}>
        {[['all', 'cardsFilterAll'], ['due', 'cardsFilterDue'], ['new', 'cardsFilterNew']].map(([value, label]) => <button key={value} type="button" className="chip t-label-large" aria-pressed={when === value} onClick={() => setWhen(value)}>{t(label)}</button>)}
      </div>
      <details className="card cards-filters">
        <summary className="t-title-medium"><Icon name="filter_list_rounded" /><span className="grow">{t('cardsFiltersTitle')}</span><Icon name="expand_more_rounded" /></summary>
        <div className="stack stretch gap-xs">
          {choices.map(([key, label, options]) => <SelectField key={key} label={t(label)} noneLabel={t('cardsFilterAny')} value={picked[key]} options={options} onChange={(value) => setPicked({ ...picked, [key]: value })} />)}
          {Object.values(picked).some(Boolean) && <div className="deck-toggle"><Button variant="text" icon="restart_alt_rounded" iconSize={18} onClick={() => setPicked(NONE)}>{t('cardsFiltersReset')}</Button></div>}
        </div>
      </details>
      <p className="t-label-medium muted" role="status">{t('cardsCountLine', { count: visible.length })}</p>
      {!visible.length && <EmptyView title={t('cardsNoMatch')} message={t('cardsNoMatchHint')} icon="search_off_rounded"><Button wide={false} onClick={showAll}>{t('cardsFilterAll')}</Button></EmptyView>}
      <ul className="stack stretch gap-xs">
        {visible.slice(0, room).map((card) => {
          const state = cardState(study, card.id);
          return (
            <li key={card.id}>
              <button type="button" className="card card-row" onClick={() => setOpen(card)}>
                <span className="row"><ContentText className="grow t-title-small lines-3">{plainFace(card, 'front')}</ContentText><span className="muted"><Icon name="lock_outline_rounded" size={20} /></span></span>
                <ContentText className="t-body-small muted lines-2">{plainFace(card, 'back')}</ContentText>
                <span className="card-tags"><Tag>{t('cardManagedBadge')}</Tag><Tag strong={isNew(state) || isDue(state, now)}>{scheduleLabel(t, state, now)}</Tag>{titles.get(card.lesson_id) && <Tag>{titles.get(card.lesson_id)}</Tag>}{(card.tags ?? []).slice(0, 3).map((tag) => <Tag key={tag}>{tag}</Tag>)}</span>
              </button>
            </li>
          );
        })}
      </ul>
      {visible.length > room && <Button variant="outlined" onClick={() => setRoom(room + AT_ONCE)}>{t('loadMore')}</Button>}
      {open && <Preview card={open} lesson={titles.get(open.lesson_id)} onClose={() => setOpen(null)} />}
    </div>
  );
}

function Preview({ card, lesson, onClose }) {
  const { t, locale } = useApp();
  const tags = [nameFrom(CARD_FORMATS, card.study_format, locale), card.assessment_action && nameFrom(CARD_ACTIONS, card.assessment_action, locale), ...(card.knowledge_kinds ?? []).map((kind) => nameFrom(CARD_KINDS, kind, locale)), ...(card.tags ?? [])].filter(Boolean);
  return (
    <Sheet title={t('cardPreviewTitle')} onClose={onClose}>
      <p className="t-body-small muted">{t('cardManagedNotice')}</p>
      {lesson && <ContentText as="p" className="t-label-small muted">{lesson}</ContentText>}
      {[['front', 'cardFaceFront'], ['hint', 'cardFaceHint'], ['back', 'cardFaceBack']].map(([face, label]) => {
        const blocks = faceOf(card, face);
        return blocks.length > 0 && <section key={face} className="preview-side"><h3 className="t-label-medium muted">{t(label)}</h3><Blocks blocks={blocks} compact /></section>;
      })}
      <div className="card-tags">{tags.map((tag, at) => <Tag key={at}>{tag}</Tag>)}</div>
      <div className="deck-toggle"><Button variant="text" onClick={onClose}>{t('close')}</Button></div>
    </Sheet>
  );
}
