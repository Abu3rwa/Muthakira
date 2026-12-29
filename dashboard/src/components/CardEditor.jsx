import { useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch } from '../app/hooks.js';
import { confirmAction, toast } from '../app/feedback.js';
import { saveCard } from '../features/library/librarySlice.js';
import {
  CARD_LIMITS,
  CARD_PRESETS,
  FACE_KEYS,
  blockTypeList,
  buildPreset,
  clone,
  draftIssues,
  lessonOptions,
  moveItem,
  newCardDraft,
  nextId,
  partLabel,
  pruneBlock,
  pruneRef,
  splitTags,
} from '../lib/libraryContent.js';
import Modal from './Modal.jsx';
import Field from './Field.jsx';
import Icon from './Icon.jsx';
import BlockEditor from './BlockEditor.jsx';
import StudentCardPreview from './StudentCardPreview.jsx';
import { FigureProvider } from './FigureView.jsx';
import { InlineError } from './States.jsx';

const FACE_LABEL = { front: 'faceFront', hint: 'faceHint', back: 'faceBack' };
const FACE_LIMIT = { front: CARD_LIMITS.frontBlocks, hint: CARD_LIMITS.hintBlocks, back: CARD_LIMITS.backBlocks };

export default function CardEditor({ subject, card = null, catalog, language, onClose, onSaved, onReload }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const lessons = useMemo(() => lessonOptions(subject), [subject]);
  const [draft, setDraft] = useState(() => newCardDraft(card));
  const [tab, setTab] = useState('front');
  const [newType, setNewType] = useState('text');
  const [preset, setPreset] = useState('');
  const [busy, setBusy] = useState(false);
  const [serverError, setServerError] = useState(null);
  const [dirty, setDirty] = useState(false);

  const blocks = draft[`${tab}_blocks`] ?? [];
  const issues = draftIssues(draft);
  const issueFields = new Set(issues.map((issue) => issue.field));
  const blockTypes = catalog?.block_types?.length ? catalog.block_types : [];
  const studyFormats = catalog?.study_formats ?? [];
  const actions = catalog?.assessment_actions ?? [];
  const kinds = catalog?.knowledge_kinds ?? [];
  const plainCard = card && (card.content_version ?? 0) === 0;
  const managed = card
    ? (card.source_refs ?? []).some((ref) => ref.origin === 'admin_library')
    : true;

  const change = (next) => {
    setDraft(next);
    setDirty(true);
    setServerError(null);
  };

  const setFace = (face, list) => change({ ...draft, [`${face}_blocks`]: list });

  const changeBlock = (face, index, block) => {
    const list = [...(draft[`${face}_blocks`] ?? [])];
    list[index] = block;
    setFace(face, list);
  };

  const removeBlock = (face, index) => {
    dispatch(
      confirmAction(
        {
          title: t('library.removeBlockTitle'),
          body: t('library.removeBlockBody'),
          confirmLabel: t('library.removeBlock'),
          tone: 'danger',
        },
        () => {
          const list = (draft[`${face}_blocks`] ?? []).filter((_entry, position) => position !== index);
          setFace(face, list);
        },
      ),
    );
  };

  const addBlock = () => {
    const blank = { id: nextId(`${tab}-${newType}`), type: newType };
    if (tab === 'hint') blank.role = 'hint';
    else if (tab === 'back') blank.role = 'answer';
    else blank.role = newType === 'text' ? 'prompt' : 'stimulus';
    blank.data = blankData(newType);
    setFace(tab, [...blocks, blank]);
  };

  const applyPreset = () => {
    const built = buildPreset(preset, language);
    if (!built) return;
    const run = () =>
      change({
        ...draft,
        front_blocks: built.front_blocks,
        hint_blocks: built.hint_blocks,
        back_blocks: built.back_blocks,
        study_format: built.study_format || draft.study_format,
        assessment_action: built.assessment_action || '',
      });
    if (!dirty) {
      run();
      return;
    }
    dispatch(
      confirmAction(
        {
          title: t('library.presetTitle'),
          body: t('library.presetBody'),
          confirmLabel: t('library.applyPreset'),
          tone: 'warning',
        },
        run,
      ),
    );
  };

  const setRef = (index, next) => {
    const list = [...draft.source_refs];
    list[index] = next;
    change({ ...draft, source_refs: list });
  };

  const toggleKind = (id) => {
    const list = draft.knowledge_kinds ?? [];
    if (list.includes(id)) change({ ...draft, knowledge_kinds: list.filter((entry) => entry !== id) });
    else if (list.length < CARD_LIMITS.kinds) change({ ...draft, knowledge_kinds: [...list, id] });
  };

  const save = async () => {
    setBusy(true);
    setServerError(null);
    const body = {
      lesson_id: draft.lesson_id || null,
      front_blocks: draft.front_blocks.map(pruneBlock),
      hint_blocks: draft.hint_blocks.map(pruneBlock),
      back_blocks: draft.back_blocks.map(pruneBlock),
      source_refs: draft.source_refs.map(pruneRef),
      study_format: draft.study_format,
      knowledge_kinds: draft.knowledge_kinds,
      assessment_action: draft.assessment_action || null,
      tags: splitTags(draft.tags),
      ...(card ? { expected_content_revision: card.content_revision } : {}),
    };
    try {
      const result = await dispatch(saveCard({ subjectId: subject.id, cardId: card?.id ?? null, body })).unwrap();
      dispatch(toast(t('library.cardSaved'), 'success'));
      onSaved(result.card);
    } catch (error) {
      setServerError(error);
      if (error?.code === 'LIBRARY_CARD_REVISION_CONFLICT') {
        dispatch(toast(t('library.revisionConflict'), 'danger', error.code));
      } else {
        dispatch(toast(t('library.cardSaveFailed'), 'danger', error?.code ?? null));
      }
    } finally {
      setBusy(false);
    }
  };

  const requestClose = () => {
    if (!dirty) {
      onClose();
      return;
    }
    dispatch(
      confirmAction(
        {
          title: t('library.unsavedTitle'),
          body: t('library.unsavedBody'),
          confirmLabel: t('library.discard'),
          tone: 'danger',
        },
        onClose,
      ),
    );
  };

  return (
    <Modal
      wide
      title={card ? t('library.editCardTitle') : t('library.newCardTitle')}
      description={t('library.cardEditorHint', { subject: subject.name })}
      onClose={requestClose}
      labelledBy="card-editor-title"
      footer={
        <>
          <span className="muted grow">
            {issues.length
              ? t('library.issuesCount', { count: issues.length })
              : t('library.blockTypesCount', { count: blockTypeList(draft.front_blocks, draft.hint_blocks, draft.back_blocks).length })}
          </span>
          <button type="button" className="btn btn--ghost" onClick={requestClose}>
            {t('app.cancel')}
          </button>
          <button type="button" className="btn btn--primary" disabled={busy || issues.length > 0} onClick={save}>
            {busy ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {busy ? t('library.savingCard') : t('library.saveCard')}
          </button>
        </>
      }
    >
      <div className="editor-grid">
        <div className="stack">
          {card ? (
            <div className="row wrap">
              <span className={`badge badge--${managed ? 'info' : 'neutral'}`}>
                {managed ? t('library.managed') : t('library.manual')}
              </span>
              <span className="muted mono">{t('library.cardRevision', { revision: card.content_revision })}</span>
            </div>
          ) : null}
          {plainCard ? <p className="notice notice--warning">{t('library.plainCardNotice')}</p> : null}

          <div className="row wrap">
            <Field label={t('library.presetStart')} inline>
              <select className="select" value={preset} onChange={(event) => setPreset(event.target.value)}>
                <option value="">{t('library.presetChoose')}</option>
                {CARD_PRESETS.map((entry) => (
                  <option key={entry.id} value={entry.id}>
                    {t(`library.${entry.labelKey}`)}
                  </option>
                ))}
              </select>
            </Field>
            <button type="button" className="btn btn--outline btn--sm" disabled={!preset} onClick={applyPreset}>
              <Icon name="spark" size={14} />
              {t('library.applyPreset')}
            </button>
          </div>

          <div className="tabs" role="tablist" aria-label={t('library.cardFaces')}>
            {FACE_KEYS.map((face) => (
              <button
                key={face}
                type="button"
                role="tab"
                aria-selected={tab === face}
                className={`tab${tab === face ? ' tab--active' : ''}`}
                onClick={() => setTab(face)}
              >
                {t(`library.${FACE_LABEL[face]}`)}
                <span className="tab__count">{(draft[`${face}_blocks`] ?? []).length}</span>
              </button>
            ))}
          </div>

          <div className="stack">
            {blocks.length === 0 ? (
              <p className="muted">{t('library.faceEmpty')}</p>
            ) : (
              blocks.map((block, index) => (
                <BlockEditor
                  key={block.id}
                  block={block}
                  face={tab}
                  catalog={catalog}
                  language={language}
                  index={index}
                  count={blocks.length}
                  onChange={(next) => changeBlock(tab, index, next)}
                  onRemove={() => removeBlock(tab, index)}
                  onMove={(position, delta) => setFace(tab, moveItem(blocks, position, delta))}
                />
              ))
            )}
          </div>

          {issues.some((issue) => issue.field.startsWith(`${tab}_blocks`)) ? (
            <div className="notice notice--warning" role="alert">
              <Icon name="alert" />
              <span>{issues.filter((issue) => issue.field.startsWith(`${tab}_blocks`)).map((issue) => t(`library.validation.${issue.key}`, issue.params)).join(' ')}</span>
            </div>
          ) : null}

          <div className="row wrap">
            <select className="select" aria-label={t('library.blockType')} value={newType} onChange={(event) => setNewType(event.target.value)}>
              {(blockTypes.length ? blockTypes : [{ id: 'text', en: 'Text', ar: 'نص' }]).map((entry) => (
                <option key={entry.id} value={entry.id}>
                  {entry[language] ?? entry.en ?? entry.id}
                </option>
              ))}
            </select>
            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={blocks.length >= FACE_LIMIT[tab]}
              onClick={addBlock}
            >
              <Icon name="plus" size={14} />
              {t('library.addBlock')}
            </button>
            {blocks.length >= FACE_LIMIT[tab] ? (
              <span className="field__hint">{t('library.faceLimit', { max: FACE_LIMIT[tab] })}</span>
            ) : null}
          </div>

          <div className="stack editor-meta">
            <Field label={t('library.cardLesson')} hint={t('library.cardLessonHint')} htmlFor="card-lesson">
              <select
                id="card-lesson"
                className="select"
                value={draft.lesson_id || ''}
                onChange={(event) => change({ ...draft, lesson_id: event.target.value })}
              >
                <option value="">{t('library.subjectCards')}</option>
                {lessons.map((lesson) => (
                  <option key={lesson.id} value={lesson.id}>
                    {lesson.unit_name} · {lesson.name}
                  </option>
                ))}
              </select>
            </Field>
            <div className="block-editor__grid">
              <Field label={t('library.studyFormat')} htmlFor="card-study-format">
                <select
                  id="card-study-format"
                  className="select"
                  value={draft.study_format}
                  onChange={(event) => change({ ...draft, study_format: event.target.value })}
                >
                  {studyFormats.length ? null : <option value="recall">recall</option>}
                  {studyFormats.map((entry) => (
                    <option key={entry.id} value={entry.id}>
                      {entry[language] ?? entry.en ?? entry.id}
                    </option>
                  ))}
                </select>
              </Field>
              <Field label={t('library.assessmentAction')} htmlFor="card-assessment-action">
                <select
                  id="card-assessment-action"
                  className="select"
                  value={draft.assessment_action || ''}
                  onChange={(event) => change({ ...draft, assessment_action: event.target.value })}
                >
                  <option value="">{t('library.none')}</option>
                  {actions.map((entry) => (
                    <option key={entry.id} value={entry.id}>
                      {entry[language] ?? entry.en ?? entry.id}
                    </option>
                  ))}
                </select>
              </Field>
            </div>
            <Field label={t('library.tags')} hint={t('library.tagsHint')} htmlFor="card-tags">
              <input
                id="card-tags"
                className="input"
                value={draft.tags}
                onChange={(event) => change({ ...draft, tags: event.target.value })}
              />
            </Field>

            <details className="editor-meta__details" open>
              <summary>
                {t('library.knowledgeKinds')} <span className="muted">({draft.knowledge_kinds.length}/{CARD_LIMITS.kinds})</span>
              </summary>
              <div className="kind-grid">
                {kinds.map((entry) => {
                  const checked = draft.knowledge_kinds.includes(entry.id);
                  return (
                    <label className="checkbox" key={entry.id}>
                      <input
                        type="checkbox"
                        checked={checked}
                        disabled={!checked && draft.knowledge_kinds.length >= CARD_LIMITS.kinds}
                        onChange={() => toggleKind(entry.id)}
                      />
                      {entry[language] ?? entry.en ?? entry.id}
                    </label>
                  );
                })}
              </div>
            </details>

            <details className="editor-meta__details" open>
              <summary>{t('library.sourceRefs')} <span className="muted">({draft.source_refs.length})</span></summary>
              <div className="stack">
                {draft.source_refs.map((ref, index) => (
                  <RefRow
                    key={ref.id}
                    refValue={ref}
                    lessons={lessons}
                    catalog={catalog}
                    language={language}
                    onChange={(next) => setRef(index, next)}
                    onRemove={() => change({ ...draft, source_refs: draft.source_refs.filter((_entry, position) => position !== index) })}
                  />
                ))}
                <button
                  type="button"
                  className="btn btn--outline btn--sm"
                  disabled={draft.source_refs.length >= CARD_LIMITS.refs}
                  onClick={() =>
                    change({
                      ...draft,
                      source_refs: [
                        ...draft.source_refs,
                        { id: nextId('ref'), lesson_id: '', part_id: '', section: '', quote: '', page_start: '', page_end: '' },
                      ],
                    })
                  }
                >
                  <Icon name="plus" size={14} />
                  {t('library.addRef')}
                </button>
              </div>
            </details>
          </div>

          {serverError ? (
            <div className="stack">
              <InlineError error={serverError} />
              {serverError.code === 'LIBRARY_CARD_REVISION_CONFLICT' && onReload ? (
                <button type="button" className="btn btn--outline btn--sm" onClick={onReload}>
                  <Icon name="refresh" size={14} />
                  {t('library.reload')}
                </button>
              ) : null}
            </div>
          ) : null}
        </div>

        <div className="stack">
          <span className="card-preview__label">{t('library.cardPreview')}</span>
          <FigureProvider subject={subject.name}>
            <StudentCardPreview
              frontBlocks={draft.front_blocks}
              hintBlocks={draft.hint_blocks}
              backBlocks={draft.back_blocks}
              language={subject.language ?? 'ar'}
            />
          </FigureProvider>
          <div className="notice">
            <Icon name="lock" size={16} />
            <span>{t('library.managedHint')}</span>
          </div>
          {issueFields.size ? (
            <span className="field__hint">{t('library.issueFields', { count: issueFields.size })}</span>
          ) : null}
        </div>
      </div>
    </Modal>
  );
}

function blankData(type) {
  switch (type) {
    case 'quote':
      return { text: '', attribution: '' };
    case 'math':
      return { tex: '', plain_text: '' };
    case 'list':
      return { ordered: false, items: [''] };
    case 'table':
      return { headers: ['', ''], rows: [['', '']], caption: '' };
    case 'image':
      return { asset_id: '', alt: '', caption: '' };
    case 'code':
      return { code: '', language: '', label: '' };
    default:
      return { text: '' };
  }
}

function RefRow({ refValue, lessons, catalog, language, onChange, onRemove }) {
  const { t } = useTranslation();
  const lesson = lessons.find((entry) => entry.id === refValue.lesson_id);
  const parts = lesson?.parts ?? [];
  const relations = catalog?.source_relations ?? [];
  const patch = (next) => onChange({ ...clone(refValue), ...next });

  return (
    <div className="block-editor">
      <div className="block-editor__head">
        <span className="mono muted grow">{refValue.id}</span>
        <span className={`badge badge--${refValue.lesson_id ? 'info' : 'neutral'}`}>
          {refValue.lesson_id ? t('library.refPlatform') : t('library.refManual')}
        </span>
        <button type="button" className="icon-btn icon-btn--danger" aria-label={t('library.removeRef')} onClick={onRemove}>
          <Icon name="close" size={14} />
        </button>
      </div>
      <div className="block-editor__grid">
        <Field label={t('library.refLesson')} htmlFor={`${refValue.id}-ref-lesson`}>
          <select
            id={`${refValue.id}-ref-lesson`}
            className="select"
            value={refValue.lesson_id ?? ''}
            onChange={(event) => patch({ lesson_id: event.target.value, part_id: '' })}
          >
            <option value="">{t('library.refManualOption')}</option>
            {lessons.map((entry) => (
              <option key={entry.id} value={entry.id}>
                {entry.unit_name} · {entry.name}
              </option>
            ))}
          </select>
        </Field>
        <Field label={t('library.refPart')} htmlFor={`${refValue.id}-ref-part`}>
          <select
            id={`${refValue.id}-ref-part`}
            className="select"
            value={refValue.part_id ?? ''}
            disabled={!parts.length}
            onChange={(event) => patch({ part_id: event.target.value })}
          >
            <option value="">{t('library.wholeLesson')}</option>
            {parts.map((part) => (
              <option key={part.id} value={part.id}>
                {partLabel(part, catalog, language)}
              </option>
            ))}
          </select>
        </Field>
      </div>
      <div className="block-editor__grid">
        <Field label={t('library.refRelation')} htmlFor={`${refValue.id}-ref-relation`}>
          <select
            id={`${refValue.id}-ref-relation`}
            className="select"
            value={refValue.relation ?? ''}
            onChange={(event) => patch({ relation: event.target.value })}
          >
            <option value="">{t('library.none')}</option>
            {relations.map((entry) => (
              <option key={entry.id} value={entry.id}>
                {entry[language] ?? entry.en ?? entry.id}
              </option>
            ))}
          </select>
        </Field>
        <div className="row" style={{ gap: 8 }}>
          <Field label={t('library.refPageStart')} htmlFor={`${refValue.id}-ref-page-start`}>
            <input
              id={`${refValue.id}-ref-page-start`}
              className="input"
              type="number"
              min="1"
              value={refValue.page_start ?? ''}
              onChange={(event) => patch({ page_start: event.target.value })}
            />
          </Field>
          <Field label={t('library.refPageEnd')} htmlFor={`${refValue.id}-ref-page-end`}>
            <input
              id={`${refValue.id}-ref-page-end`}
              className="input"
              type="number"
              min="1"
              value={refValue.page_end ?? ''}
              onChange={(event) => patch({ page_end: event.target.value })}
            />
          </Field>
        </div>
      </div>
      <Field label={t('library.refQuote')} hint={t('library.refQuoteHint')} htmlFor={`${refValue.id}-ref-quote`}>
        <textarea
          id={`${refValue.id}-ref-quote`}
          className="textarea"
          rows={2}
          value={refValue.quote ?? ''}
          onChange={(event) => patch({ quote: event.target.value })}
        />
      </Field>
      {!refValue.lesson_id && !String(refValue.quote ?? '').trim() ? (
        <span className="field__error">{t('library.validation.refSource')}</span>
      ) : null}
    </div>
  );
}
