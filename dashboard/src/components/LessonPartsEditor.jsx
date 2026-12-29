import { useCallback, useEffect, useMemo, useReducer, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch } from '../app/hooks.js';
import { confirmAction, toast } from '../app/feedback.js';
import { updateLessonParts } from '../features/library/librarySlice.js';
import {
  blankCanonicalBlock,
  canonicalBlockIssues,
  clone,
  moveItem,
  newPart,
  nextId,
  normalizePart,
} from '../lib/libraryContent.js';
import { CANONICAL_BLOCK_TYPES, canonicalTypeLabel } from '../features/library/canonicalManifest.js';
import Modal from './Modal.jsx';
import Field from './Field.jsx';
import Icon from './Icon.jsx';
import LessonBlockEditor from './LessonBlockEditor.jsx';
import BlockView from './BlockView.jsx';
import { FigureProvider } from './FigureView.jsx';
import { InlineError } from './States.jsx';

const AUTOSAVE_DELAY = 1000;

const draftKey = (lessonId) => `library.draft.${lessonId}`;

function readLocalDraft(lessonId) {
  try {
    const raw = localStorage.getItem(draftKey(lessonId));
    if (!raw) return null;
    const value = JSON.parse(raw);
    return Array.isArray(value?.parts) ? value : null;
  } catch {
    return null;
  }
}

function writeLocalDraft(lessonId, parts, revision) {
  try {
    localStorage.setItem(
      draftKey(lessonId),
      JSON.stringify({ parts, base_revision: revision, saved_at: new Date().toISOString() }),
    );
  } catch {
    // A full or blocked storage must not break the editor itself.
  }
}

function clearLocalDraft(lessonId) {
  try {
    localStorage.removeItem(draftKey(lessonId));
  } catch {
    // Ignore: the draft is only a convenience copy.
  }
}

const SAVE_STATE_LABEL = {
  unsaved: 'library.stateUnsaved',
  saving: 'library.stateSaving',
  saved: 'library.stateSaved',
  conflict: 'library.stateConflict',
  error: 'library.stateError',
};

export default function LessonPartsEditor({ lesson, subject, catalog, language, onClose, onSaved, onReload }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const [parts, setParts] = useState(() => clone(lesson.parts ?? []));
  const [invalidBlocks, setInvalidBlocks] = useState(() => new Set());
  const [preview, setPreview] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState(null);
  const [dirty, setDirty] = useState(false);
  const [revision, setRevision] = useState(lesson.revision);
  const [saveState, setSaveState] = useState('idle');
  const [localDraft, setLocalDraft] = useState(() => {
    const stored = readLocalDraft(lesson.id);
    if (!stored) return null;
    // An identical copy is stale bookkeeping, not work worth restoring.
    if (JSON.stringify(stored.parts) === JSON.stringify(lesson.parts ?? [])) {
      clearLocalDraft(lesson.id);
      return null;
    }
    return stored;
  });

  const partsRef = useRef(parts);
  partsRef.current = parts;
  const revisionRef = useRef(lesson.revision);
  const issuesRef = useRef([]);
  const dirtyRef = useRef(false);
  const savingRef = useRef(false);
  const pendingRef = useRef(false);
  const timerRef = useRef(null);
  const savedJsonRef = useRef(JSON.stringify(lesson.parts ?? []));
  // Undo/redo is session state only: it never undoes publishing, verification,
  // or any other explicit action.
  const historyRef = useRef({ past: [], future: [] });
  const [, repaintHistory] = useReducer((value) => value + 1, 0);

  const structured = (lesson.content_version ?? 0) > 0;
  const existingIds = useMemo(() => new Set(parts.map((part) => part.id)), [parts]);

  const normalizedSnapshot = () => JSON.stringify(partsRef.current.map(normalizePart));

  const persist = async ({ manual = false } = {}) => {
    if (savingRef.current) {
      pendingRef.current = true;
      return;
    }
    const payload = partsRef.current.map(normalizePart);
    if (!payload.length) return;
    const snapshot = JSON.stringify(payload);
    if (snapshot === savedJsonRef.current) {
      setDirty(false);
      dirtyRef.current = false;
      setSaveState('saved');
      clearLocalDraft(lesson.id);
      if (manual) onSaved({ ...lesson, revision: revisionRef.current });
      return;
    }
    savingRef.current = true;
    setSaveState('saving');
    setError(null);
    if (manual) setBusy(true);
    try {
      const result = await dispatch(
        updateLessonParts({
          id: lesson.id,
          parts: payload,
          expected_revision: revisionRef.current,
        }),
      ).unwrap();
      revisionRef.current = result.lesson.revision;
      setRevision(result.lesson.revision);
      savedJsonRef.current = snapshot;
      clearLocalDraft(lesson.id);
      setLocalDraft(null);
      if (normalizedSnapshot() === snapshot) {
        dirtyRef.current = false;
        setDirty(false);
        setSaveState('saved');
        if (manual) {
          dispatch(toast(t('library.structureSaved'), 'success'));
          onSaved(result.lesson);
        }
      } else {
        // Edits arrived while the save was in flight; the queued copy is the
        // one that will be written next.
        pendingRef.current = true;
        setSaveState('unsaved');
      }
    } catch (err) {
      setError(err);
      const conflict = err?.code === 'LIBRARY_LESSON_REVISION_CONFLICT';
      setSaveState(conflict ? 'conflict' : 'error');
      // Never lose the author's text to a failed save: keep a device copy.
      writeLocalDraft(lesson.id, partsRef.current, revisionRef.current);
      if (manual) {
        dispatch(toast(t('library.structureFailed'), 'danger', err?.code ?? null));
      }
    } finally {
      savingRef.current = false;
      if (manual) setBusy(false);
      if (pendingRef.current) {
        pendingRef.current = false;
        scheduleAutosave();
      }
    }
  };

  function scheduleAutosave() {
    clearTimeout(timerRef.current);
    timerRef.current = setTimeout(() => {
      timerRef.current = null;
      if (dirtyRef.current && issuesRef.current.length === 0) persist();
    }, AUTOSAVE_DELAY);
  }

  const applyParts = (next) => {
    setParts(next);
    setDirty(true);
    dirtyRef.current = true;
    setError(null);
    setSaveState('unsaved');
    scheduleAutosave();
  };

  const change = (next) => {
    const snapshot = JSON.stringify(partsRef.current);
    const history = historyRef.current;
    if (history.past[history.past.length - 1] !== snapshot) {
      history.past.push(snapshot);
      if (history.past.length > 50) history.past.shift();
    }
    history.future = [];
    repaintHistory();
    applyParts(next);
  };

  const undo = () => {
    const history = historyRef.current;
    if (!history.past.length) return;
    history.future.push(JSON.stringify(partsRef.current));
    applyParts(clone(JSON.parse(history.past.pop())));
    repaintHistory();
  };

  const redo = () => {
    const history = historyRef.current;
    if (!history.future.length) return;
    history.past.push(JSON.stringify(partsRef.current));
    applyParts(clone(JSON.parse(history.future.pop())));
    repaintHistory();
  };

  useEffect(() => () => clearTimeout(timerRef.current), []);

  useEffect(() => {
    const onKeyDown = (event) => {
      if (!(event.ctrlKey || event.metaKey) || event.altKey) return;
      const target = event.target;
      // Text fields keep the browser's own character-level undo.
      if (['INPUT', 'TEXTAREA', 'SELECT'].includes(target?.tagName) || target?.isContentEditable) return;
      const key = String(event.key).toLowerCase();
      if (key === 'z') {
        event.preventDefault();
        if (event.shiftKey) redo();
        else undo();
      } else if (key === 'y') {
        event.preventDefault();
        redo();
      }
    };
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  });

  const freshId = (prefix) => {
    let id = nextId(prefix);
    while (existingIds.has(id)) id = nextId(prefix);
    return id;
  };

  const markInvalid = useCallback((blockId, flag) => {
    setInvalidBlocks((previous) => {
      if (previous.has(blockId) === flag) return previous;
      const next = new Set(previous);
      if (flag) next.add(blockId);
      else next.delete(blockId);
      return next;
    });
  }, []);

  const issues = useMemo(() => {
    const list = [];
    if (!parts.length) list.push(t('library.validation.partsEmpty'));
    const ids = new Set();
    for (const [index, part] of parts.entries()) {
      if (!String(part.id ?? '').trim()) list.push(t('library.validation.partId', { index: index + 1 }));
      if (ids.has(part.id)) list.push(t('library.validation.partDuplicate', { id: part.id }));
      ids.add(part.id);
      const start = Number(part.page_start);
      const end = Number(part.page_end);
      if (Number(end) && (!Number(start) || end < start)) {
        list.push(t('library.validation.refPages', { index: index + 1 }));
      }
      if (!(part.blocks ?? []).length) list.push(t('library.validation.partBlocks', { index: index + 1 }));
      for (const block of part.blocks ?? []) {
        for (const issue of canonicalBlockIssues(block, language)) {
          list.push(t(`library.validation.${issue.key}`, issue.params));
        }
        if (invalidBlocks.has(block.id)) list.push(t('library.validation.invalidJson'));
      }
    }
    return list;
  }, [parts, invalidBlocks, language, t]);

  issuesRef.current = issues;
  const canUndo = historyRef.current.past.length > 0;
  const canRedo = historyRef.current.future.length > 0;

  const restoreDraft = () => {
    if (!localDraft) return;
    // Recovered work is loaded as unsaved but not auto-written: a draft kept
    // after a conflict must not silently overwrite the newer server copy.
    clearTimeout(timerRef.current);
    timerRef.current = null;
    setParts(clone(localDraft.parts));
    setDirty(true);
    dirtyRef.current = true;
    setError(null);
    setSaveState('unsaved');
    // The device copy stays until a save succeeds, so closing again still
    // finds it; only the notice is dismissed.
    setLocalDraft(null);
  };

  const discardDraft = () => {
    clearLocalDraft(lesson.id);
    setLocalDraft(null);
  };

  const startFromPlain = () => {
    const content = String(lesson.content ?? '').trim();
    const chunks = [];
    for (let offset = 0; offset < content.length; offset += 4500) {
      chunks.push(content.slice(offset, offset + 4500));
    }
    const blocks = (chunks.length ? chunks : ['']).map((chunk) => ({
      id: freshId('part-text'),
      type: 'text',
      data: { text: chunk },
    }));
    change([
      {
        id: freshId('part'),
        role: 'source_material',
        heading: '',
        page_start: null,
        page_end: null,
        kinds: [],
        blocks,
      },
    ]);
  };

  const save = () => {
    clearTimeout(timerRef.current);
    timerRef.current = null;
    persist({ manual: true });
  };

  const convertToPlain = () => {
    dispatch(
      confirmAction(
        {
          title: t('library.convertTitle'),
          body: t('library.convertBody'),
          confirmLabel: t('library.convertPlain'),
          tone: 'danger',
        },
        async () => {
          setBusy(true);
          setError(null);
          try {
            const result = await dispatch(
              updateLessonParts({ id: lesson.id, convert_to_plain: true, expected_revision: revisionRef.current }),
            ).unwrap();
            dispatch(toast(t('library.convertDone'), 'success'));
            onSaved(result.lesson);
          } catch (err) {
            setError(err);
            dispatch(toast(t('library.structureFailed'), 'danger', err?.code ?? null));
          } finally {
            setBusy(false);
          }
        },
      ),
    );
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
      title={t('library.structureTitle', { lesson: lesson.name })}
      description={t('library.structureHint')}
      onClose={requestClose}
      labelledBy="lesson-parts-title"
      footer={
        <>
          <span className="muted grow">
            {t('library.partsCount', { count: parts.length })} · {t('library.revisionLabel', { revision })}
            {SAVE_STATE_LABEL[saveState] ? <> · {t(SAVE_STATE_LABEL[saveState])}</> : null}
          </span>
          <button type="button" className="btn btn--ghost" onClick={requestClose}>
            {t('app.cancel')}
          </button>
          <button
            type="button"
            className="btn btn--primary"
            disabled={busy || saveState === 'saving' || issues.length > 0}
            onClick={save}
          >
            {busy || saveState === 'saving' ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {busy || saveState === 'saving' ? t('library.savingStructure') : t('library.saveStructure')}
          </button>
        </>
      }
    >
      <div className="stack">
        {localDraft ? (
          <div className="notice notice--warning" role="status">
            <Icon name="history" />
            <div className="grow stack">
              <strong>{t('library.localDraftTitle')}</strong>
              <span>
                {t('library.localDraftBody', {
                  when: localDraft.saved_at ? new Date(localDraft.saved_at).toLocaleString() : '',
                })}
              </span>
              <div className="row wrap">
                <button type="button" className="btn btn--outline btn--sm" onClick={restoreDraft}>
                  {t('library.localDraftRestore')}
                </button>
                <button type="button" className="btn btn--ghost btn--sm" onClick={discardDraft}>
                  {t('library.localDraftDiscard')}
                </button>
              </div>
            </div>
          </div>
        ) : null}

        {!structured ? (
          <div className="notice notice--warning">
            <Icon name="alert" />
            <div className="grow stack">
              <strong>{t('library.plainLesson')}</strong>
              <span>{t('library.plainLessonHint')}</span>
              <div>
                <button type="button" className="btn btn--outline btn--sm" onClick={startFromPlain}>
                  <Icon name="spark" size={14} />
                  {t('library.startStructured')}
                </button>
              </div>
            </div>
          </div>
        ) : (
          <div className="row wrap">
            <span className="badge badge--success">{t('library.structured')}</span>
            <span className="grow" />
            <button type="button" className="btn btn--ghost btn--sm" onClick={convertToPlain}>
              {t('library.convertPlain')}
            </button>
          </div>
        )}

        <div className="row wrap">
          <button
            type="button"
            className={`btn btn--outline btn--sm${preview ? ' btn--active' : ''}`}
            onClick={() => setPreview(!preview)}
          >
            <Icon name="eye" size={14} />
            {preview ? t('library.editStructure') : t('library.previewStructure')}
          </button>
          <button
            type="button"
            className="btn btn--ghost btn--sm"
            disabled={!canUndo}
            title={`${t('library.undo')} (Ctrl+Z)`}
            onClick={undo}
          >
            <Icon name="history" size={14} />
            {t('library.undo')}
          </button>
          <button
            type="button"
            className="btn btn--ghost btn--sm"
            disabled={!canRedo}
            title={`${t('library.redo')} (Ctrl+Shift+Z)`}
            onClick={redo}
          >
            <Icon name="refresh" size={14} />
            {t('library.redo')}
          </button>
          <span className="grow" />
          <button type="button" className="btn btn--outline btn--sm" onClick={() => change([...parts, newPart()])}>
            <Icon name="plus" size={14} />
            {t('library.addPart')}
          </button>
        </div>

        {preview ? (
          <div className="lesson-reader" dir={language === 'ar' ? 'rtl' : 'ltr'} lang={language}>
            {parts.length === 0 ? <p className="muted">{t('library.partsEmpty')}</p> : null}
            {parts.map((part, index) => (
              <section className="lesson-reader__part" key={part.id}>
                <header className="lesson-reader__head">
                  <span className="lesson-reader__index">{index + 1}</span>
                  <h3>
                    {String(part.heading ?? '').trim() ||
                      (catalog?.lesson_roles ?? []).find((entry) => entry.id === part.role)?.[language] ||
                      part.role}
                  </h3>
                  {Number(part.page_start) ? (
                    <span className="muted mono">
                      {t('library.pageShort')} {part.page_start}
                      {Number(part.page_end) && Number(part.page_end) !== Number(part.page_start)
                        ? `–${part.page_end}`
                        : ''}
                    </span>
                  ) : null}
                </header>
                <FigureProvider subject={subject}>
                  <BlockView blocks={part.blocks} />
                </FigureProvider>
              </section>
            ))}
          </div>
        ) : (
          <div className="stack">
            {parts.length === 0 ? <p className="muted">{t('library.partsEmpty')}</p> : null}
            {parts.map((part, index) => (
              <PartCard
                key={part.id}
                part={part}
                index={index}
                count={parts.length}
                catalog={catalog}
                language={language}
                onInvalidChange={markInvalid}
                onChange={(next) => change(parts.map((entry, position) => (position === index ? next : entry)))}
                onRemove={() =>
                  dispatch(
                    confirmAction(
                      {
                        title: t('library.removePartTitle'),
                        body: t('library.removePartBody'),
                        confirmLabel: t('library.removePart'),
                        tone: 'danger',
                      },
                      () => change(parts.filter((_entry, position) => position !== index)),
                    ),
                  )
                }
                onMove={(position, delta) => change(moveItem(parts, position, delta))}
              />
            ))}
          </div>
        )}

        {issues.length ? (
          <div className="notice notice--warning" role="alert">
            <Icon name="alert" />
            <ul style={{ margin: 0, paddingInlineStart: 18 }}>
              {issues.slice(0, 10).map((issue, index) => (
                <li key={index}>{issue}</li>
              ))}
            </ul>
          </div>
        ) : null}

        {error ? (
          <div className="stack">
            <InlineError error={error} />
            {error.code === 'LIBRARY_LESSON_REVISION_CONFLICT' && onReload ? (
              <button type="button" className="btn btn--outline btn--sm" onClick={onReload}>
                <Icon name="refresh" size={14} />
                {t('library.reload')}
              </button>
            ) : null}
          </div>
        ) : null}
      </div>
    </Modal>
  );
}

function PartCard({ part, index, count, catalog, language, onChange, onRemove, onMove, onInvalidChange }) {
  const { t } = useTranslation();
  const [newType, setNewType] = useState('text');
  const roles = catalog?.lesson_roles ?? [];
  const kinds = catalog?.knowledge_kinds ?? [];
  const blocks = part.blocks ?? [];

  const patch = (next) => onChange({ ...part, ...next });
  const setBlocks = (list) => patch({ blocks: list });

  const toggleKind = (id) => {
    const list = part.kinds ?? [];
    patch({
      kinds: list.includes(id) ? list.filter((entry) => entry !== id) : [...list, id],
    });
  };

  const addBlock = () => {
    setBlocks([...blocks, blankCanonicalBlock(newType, { id: nextId(`part-${newType}`) })]);
  };

  return (
    <div className="part-card">
      <div className="part-card__head">
        <span className="part-card__index">{index + 1}</span>
        <Field label={t('library.partRole')} inline htmlFor={`${part.id}-role`}>
          <select
            id={`${part.id}-role`}
            className="select" value={part.role} onChange={(event) => patch({ role: event.target.value })}>
            {roles.length ? null : <option value={part.role}>{part.role}</option>}
            {roles.map((entry) => (
              <option key={entry.id} value={entry.id}>
                {entry[language] ?? entry.en ?? entry.id}
              </option>
            ))}
          </select>
        </Field>
        <span className="grow" />
        <button
          type="button"
          className="icon-btn"
          aria-label={t('library.moveUp')}
          title={t('library.moveUp')}
          disabled={index === 0}
          onClick={() => onMove(index, -1)}
        >
          <Icon name="chevronDown" size={14} style={{ transform: 'rotate(180deg)' }} />
        </button>
        <button
          type="button"
          className="icon-btn"
          aria-label={t('library.moveDown')}
          title={t('library.moveDown')}
          disabled={index === count - 1}
          onClick={() => onMove(index, 1)}
        >
          <Icon name="chevronDown" size={14} />
        </button>
        <button type="button" className="icon-btn icon-btn--danger" aria-label={t('library.removePart')} title={t('library.removePart')} onClick={onRemove}>
          <Icon name="close" size={14} />
        </button>
      </div>

      <div className="block-editor__grid">
        <Field label={t('library.partHeading')} htmlFor={`${part.id}-heading`}>
          <input
            id={`${part.id}-heading`}
            className="input" value={part.heading ?? ''} onChange={(event) => patch({ heading: event.target.value })} />
        </Field>
        <div className="row" style={{ gap: 8 }}>
          <Field label={t('library.refPageStart')} htmlFor={`${part.id}-page-start`}>
            <input
              id={`${part.id}-page-start`}
              className="input"
              type="number"
              min="1"
              value={part.page_start ?? ''}
              onChange={(event) => patch({ page_start: event.target.value })}
            />
          </Field>
          <Field label={t('library.refPageEnd')} htmlFor={`${part.id}-page-end`}>
            <input
              id={`${part.id}-page-end`}
              className="input"
              type="number"
              min="1"
              value={part.page_end ?? ''}
              onChange={(event) => patch({ page_end: event.target.value })}
            />
          </Field>
        </div>
      </div>

      <details className="editor-meta__details">
        <summary>
          {t('library.partKinds')} <span className="muted">({(part.kinds ?? []).length})</span>
        </summary>
        <div className="kind-grid kind-grid--compact">
          {kinds.map((entry) => (
            <label className="checkbox" key={entry.id}>
              <input
                type="checkbox"
                checked={(part.kinds ?? []).includes(entry.id)}
                disabled={!(part.kinds ?? []).includes(entry.id) && (part.kinds ?? []).length >= 8}
                onChange={() => toggleKind(entry.id)}
              />
              {entry[language] ?? entry.en ?? entry.id}
            </label>
          ))}
        </div>
      </details>

      <div className="stack">
        {blocks.map((block, blockIndex) => (
          <LessonBlockEditor
            key={block.id}
            block={block}
            language={language}
            index={blockIndex}
            count={blocks.length}
            onChange={(next) => setBlocks(blocks.map((entry, position) => (position === blockIndex ? next : entry)))}
            onRemove={() => setBlocks(blocks.filter((_entry, position) => position !== blockIndex))}
            onMove={(position, delta) => setBlocks(moveItem(blocks, position, delta))}
            onInvalidChange={(flag) => onInvalidChange?.(block.id, flag)}
          />
        ))}
        <div className="row wrap">
          <select className="select" aria-label={t('library.blockType')} value={newType} onChange={(event) => setNewType(event.target.value)}>
            {CANONICAL_BLOCK_TYPES.map((entry) => (
              <option key={entry.id} value={entry.id}>
                {canonicalTypeLabel(entry.id, language)}
              </option>
            ))}
          </select>
          <button type="button" className="btn btn--outline btn--sm" disabled={blocks.length >= 20} onClick={addBlock}>
            <Icon name="plus" size={14} />
            {t('library.addBlock')}
          </button>
        </div>
      </div>
    </div>
  );
}
