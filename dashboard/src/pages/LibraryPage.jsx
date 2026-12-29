import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { can } from '../app/permissions.js';
import { confirmAction, toast } from '../app/feedback.js';
import {
  applyCardImport,
  applyImport,
  clearCardPreview,
  clearDetail,
  clearExercises,
  clearPreview,
  deleteSubject,
  fetchCatalog,
  fetchLessonExercises,
  fetchSubject,
  fetchSubjects,
  previewCardImport,
  previewImport,
  runDeliveryDiagnostics,
  setLessonPublished,
  setSubjectFamily,
  setSubjectPublished,
} from '../features/library/librarySlice.js';
import { readCsvFile } from '../lib/csv.js';
import { api } from '../lib/api.js';
import {
  buildLibraryCardsPrompt,
  buildLibraryExercisesPrompt,
  buildLibraryPrompt,
  copyText,
} from '../lib/importPrompt.js';
import { cardSummary, catalogLabelFor, familyLabel } from '../lib/libraryContent.js';
import Icon from '../components/Icon.jsx';
import ListPanel from '../components/ListPanel.jsx';
import Modal from '../components/Modal.jsx';
import ReviewPanel from '../components/ReviewPanel.jsx';
import SearchInput from '../components/SearchInput.jsx';
import CardEditor from '../components/CardEditor.jsx';
import LessonExercisesPanel from '../components/LessonExercisesPanel.jsx';
import LessonPartsEditor from '../components/LessonPartsEditor.jsx';
import SourcesPanel from '../components/SourcesPanel.jsx';
import { DateCell, Ltr } from '../components/Data.jsx';
import { EmptyState, ErrorState, InlineError, Loading } from '../components/States.jsx';

const READ_ERRORS = {
  FILE_TOO_LARGE: 'library.fileTooLarge',
  NOT_CSV: 'library.notCsv',
  READ_FAILED: 'library.readFailed',
  NO_FILE: 'library.noFile',
};

const DELETE_ERRORS = {
  LIBRARY_SUBJECT_PUBLISHED: 'library.deletePublished',
  LIBRARY_SUBJECT_HAS_HISTORY: 'library.deleteHasHistory',
};

const LEVEL_LABEL = { 1: 'library.level1', 2: 'library.level2', 3: 'library.level3' };

const filePart = (value) =>
  String(value ?? '')
    .trim()
    .replace(/[\\/:*?"<>|\s]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'library';

const SAMPLE_FILE = 'subjects.csv';
const CARD_SAMPLE_FILE = 'library_cards.csv';
const EXERCISE_SAMPLE_FILE = 'library_exercises.csv';

export default function LibraryPage() {
  const { t, i18n } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.library);
  const role = useAppSelector((slice) => slice.auth.user?.role);
  const writable = can(role, 'library.write');
  const deletable = can(role, 'library.delete');
  const input = useRef(null);
  const cardInput = useRef(null);
  const [text, setText] = useState('');
  const [fileName, setFileName] = useState(null);
  const [readError, setReadError] = useState(null);
  const [cardTarget, setCardTarget] = useState(null);
  const [cardText, setCardText] = useState('');
  const [cardFileName, setCardFileName] = useState(null);
  const [cardReadError, setCardReadError] = useState(null);
  const [lessonEditing, setLessonEditing] = useState(null);
  const [cardEditing, setCardEditing] = useState(null);
  const [exerciseLesson, setExerciseLesson] = useState(null);
  const [exportingId, setExportingId] = useState(null);

  const language = i18n.language.startsWith('ar') ? 'ar' : 'en';
  const catalog = state.catalog ?? {};

  useEffect(() => {
    dispatch(fetchSubjects({ limit: 100 }));
    dispatch(fetchCatalog());
  }, [dispatch]);

  const pick = async (file) => {
    setReadError(null);
    try {
      const content = await readCsvFile(file);
      setText(content);
      setFileName(file.name);
      dispatch(previewImport(content));
    } catch (error) {
      setText('');
      setFileName(null);
      setReadError(t(READ_ERRORS[error.message] ?? 'library.readFailed'));
      dispatch(clearPreview());
    }
  };

  const resetInput = () => {
    if (input.current) input.current.value = '';
  };

  const openCards = (subject) => {
    dispatch(clearCardPreview());
    setCardTarget(subject);
    setCardText('');
    setCardFileName(null);
    setCardReadError(null);
  };

  const closeCards = () => {
    setCardTarget(null);
    setCardText('');
    setCardFileName(null);
    setCardReadError(null);
    if (cardInput.current) cardInput.current.value = '';
    dispatch(clearCardPreview());
  };

  // The export is the same column contract the importer reads, so the file can
  // be edited in a spreadsheet and imported back without touching ids.
  const exportSubject = async (subject) => {
    setExportingId(subject.id);
    try {
      const blob = await api.blob(`/admin/library/subjects/${subject.id}/export`);
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `${filePart(subject.name)}-${filePart(subject.academic_year)}.csv`;
      document.body.append(link);
      link.click();
      link.remove();
      URL.revokeObjectURL(url);
      dispatch(toast(t('library.exportStarted'), 'success'));
    } catch (error) {
      dispatch(toast(t('library.exportFailed'), 'danger', error?.code ?? null));
    } finally {
      setExportingId(null);
    }
  };

  const pickCards = async (file) => {
    setCardReadError(null);
    try {
      const content = await readCsvFile(file);
      setCardText(content);
      setCardFileName(file.name);
      dispatch(previewCardImport({ id: cardTarget.id, csv: content }));
    } catch (error) {
      setCardText('');
      setCardFileName(null);
      setCardReadError(t(READ_ERRORS[error.message] ?? 'library.readFailed'));
      dispatch(clearCardPreview());
    }
  };

  const applyCards = async () => {
    const subjectId = cardTarget?.id;
    try {
      const result = await dispatch(applyCardImport({ id: subjectId, csv: cardText })).unwrap();
      const summary = result?.summary ?? {};
      dispatch(
        toast(
          t('library.cardsApplied', { created: summary.created ?? 0, updated: summary.updated ?? 0 }),
          'success',
        ),
      );
      closeCards();
      dispatch(fetchSubjects({ limit: 100 }));
      if (state.detailId === subjectId) dispatch(fetchSubject(subjectId));
    } catch (error) {
      dispatch(toast(t('library.cardsApplyFailed'), 'danger', error?.code ?? null));
    }
  };

  const copyCardPrompt = async () => {
    const copied = await copyText(buildLibraryCardsPrompt(i18n.language));
    dispatch(toast(t(copied ? 'import.copied' : 'import.copyFailed'), copied ? 'success' : 'danger'));
  };

  const copyExercisePrompt = async () => {
    const copied = await copyText(buildLibraryExercisesPrompt(i18n.language));
    dispatch(toast(t(copied ? 'import.copied' : 'import.copyFailed'), copied ? 'success' : 'danger'));
  };

  const refreshExercises = () => {
    if (state.exerciseLessonId) dispatch(fetchLessonExercises(state.exerciseLessonId));
  };

  const apply = async () => {
    try {
      const result = await dispatch(applyImport(text)).unwrap();
      const summary = result?.summary ?? {};
      dispatch(
        toast(t('library.applied', { created: summary.created ?? 0, updated: summary.updated ?? 0 }), 'success'),
      );
      setText('');
      setFileName(null);
      resetInput();
      dispatch(fetchSubjects({ limit: 100 }));
      if (state.detailId) dispatch(fetchSubject(state.detailId));
      refreshExercises();
    } catch (error) {
      dispatch(toast(t('library.applyFailed'), 'danger', error?.code ?? null));
    }
  };

  const setPublished = async (subject, published) => {
    await dispatch(setSubjectPublished({ id: subject.id, published }));
    if (state.detailId === subject.id) dispatch(fetchSubject(subject.id));
  };

  const toggleSubject = (subject) => {
    if (!subject.published) {
      setPublished(subject, true);
      return;
    }
    dispatch(
      confirmAction(
        {
          title: t('library.confirmUnpublish'),
          body: t('library.confirmUnpublishBody'),
          confirmLabel: t('library.unpublish'),
          tone: 'danger',
        },
        () => setPublished(subject, false),
      ),
    );
  };

  const removeSubject = async (subject) => {
    const result = await dispatch(deleteSubject(subject.id));
    if (result.meta?.requestStatus === 'fulfilled') {
      dispatch(toast(t('library.deleted', { name: subject.name }), 'success'));
      return;
    }
    const key = DELETE_ERRORS[result.payload?.code];
    dispatch(toast(t('library.deleteFailed'), 'danger', key ? t(key) : null));
  };

  // Permanent removal is typed, not clicked: the subject name has to be
  // reproduced so a row action cannot wipe a curriculum by accident.
  const confirmDeleteSubject = (subject) => {
    dispatch(
      confirmAction(
        {
          title: t('library.confirmDelete', { name: subject.name }),
          body: t('library.confirmDeleteBody'),
          confirmLabel: t('library.deleteAction'),
          requireText: subject.name,
          tone: 'danger',
        },
        () => removeSubject(subject),
      ),
    );
  };

  const copyPrompt = async () => {
    const copied = await copyText(buildLibraryPrompt(i18n.language));
    dispatch(toast(t(copied ? 'import.copied' : 'import.copyFailed'), copied ? 'success' : 'danger'));
  };

  const toggleLesson = async (lesson, subject) => {
    const run = async () => {
      await dispatch(setLessonPublished({ id: lesson.id, published: !lesson.published }));
      dispatch(fetchSubject(subject.id));
    };
    if (!lesson.published) {
      await run();
      return;
    }
    dispatch(
      confirmAction(
        {
          title: t('library.confirmLessonUnpublish'),
          body: t('library.confirmLessonUnpublishBody'),
          confirmLabel: t('library.unpublish'),
          tone: 'danger',
        },
        run,
      ),
    );
  };

  const publishChanges = async (lesson, subject) => {
    const result = await dispatch(setLessonPublished({ id: lesson.id, published: true }));
    dispatch(fetchSubject(subject.id));
    if (result.meta?.requestStatus === 'fulfilled') {
      dispatch(toast(t('library.publishChangesDone'), 'success'));
    }
  };

  const openSubject = (subject) => {
    if (state.detail?.id === subject.id) {
      dispatch(clearDetail());
    } else {
      dispatch(fetchSubject(subject.id));
    }
  };

  const preview = state.preview;
  const canApply = Boolean(preview) && state.previewStatus === 'ready' && !state.applying;
  const canApplyCards =
    Boolean(state.cardPreview) && state.cardPreviewStatus === 'ready' && !state.cardApplying;

  const columns = [
    {
      key: 'class_level',
      label: t('library.classLevel'),
      render: (row) => <Ltr>{t(LEVEL_LABEL[row.class_level] ?? 'library.classLevel')}</Ltr>,
    },
    { key: 'name', label: t('library.subject'), render: (row) => <strong>{row.name}</strong> },
    {
      key: 'academic_year',
      label: t('library.year'),
      render: (row) => <Ltr>{row.academic_year}</Ltr>,
    },
    {
      key: 'language',
      label: t('library.language'),
      render: (row) => <Ltr>{row.language}</Ltr>,
    },
    {
      key: 'subject_family',
      label: t('library.subjectFamily'),
      render: (row) => familyLabel(catalog, row.subject_family, language),
    },
    {
      key: 'lessons',
      label: t('library.lessons'),
      render: (row) => (
        <span className="num nowrap">
          {t('library.publishedCount', { published: row.published_lesson_count ?? 0, total: row.lesson_count ?? 0 })}
        </span>
      ),
    },
    {
      key: 'cards',
      label: t('library.cardsCount'),
      render: (row) => <span className="num">{row.card_count ?? 0}</span>,
    },
    {
      key: 'published',
      label: t('library.status'),
      render: (row) => (
        <span className={`badge badge--${row.published ? 'success' : 'warning'}`}>
          {row.published ? t('library.published') : t('library.draft')}
        </span>
      ),
    },
    {
      key: 'actions',
      label: '',
      render: (row) => (
        <span className="row" style={{ gap: 6 }}>
          <button type="button" className="btn btn--outline btn--sm" onClick={() => openSubject(row)}>
            <Icon name="eye" size={14} />
            {t('library.view')}
          </button>
          {writable ? (
            <button type="button" className="btn btn--sm btn--outline" onClick={() => openCards(row)}>
              <Icon name="tag" size={14} />
              {t('library.cardsImportAction')}
            </button>
          ) : null}
          {writable ? (
            <button
              type="button"
              className="btn btn--sm btn--outline"
              disabled={state.mutatingId === row.id}
              onClick={() => toggleSubject(row)}
            >
              <Icon name={row.published ? 'minus' : 'check'} size={14} />
              {row.published ? t('library.unpublish') : t('library.publish')}
            </button>
          ) : null}
          {deletable && !row.published ? (
            <button
              type="button"
              className="btn btn--sm btn--danger"
              disabled={state.mutatingId === row.id}
              onClick={() => confirmDeleteSubject(row)}
              title={t('library.deleteHint')}
            >
              <Icon name="trash" size={14} />
              {t('library.deleteAction')}
            </button>
          ) : null}
        </span>
      ),
    },
  ];

  return (
    <div className="page">
      <div className="page-head">
        <div className="page-head__title">
          <h1>{t('library.title')}</h1>
          <p>{t('library.subtitle')}</p>
        </div>
        <div className="page-head__actions">
          <span className="muted mono">{t('library.count', { count: state.total })}</span>
          <button
            type="button"
            className="btn btn--outline btn--sm"
            onClick={() => dispatch(fetchSubjects({ limit: 100 }))}
            disabled={state.status === 'loading'}
          >
            <Icon name="refresh" size={14} />
            {t('app.refresh')}
          </button>
        </div>
      </div>

      {role === 'owner' ? (
        <div className="card">
          <div className="card__head">
            <Icon name="check" />
            <h2 className="grow">{t('library.deliveryTitle')}</h2>
            <button
              type="button"
              className="btn btn--outline btn--sm"
              onClick={() => dispatch(runDeliveryDiagnostics())}
              disabled={state.diagnosticsStatus === 'loading'}
            >
              {state.diagnosticsStatus === 'loading' ? (
                <span className="spinner" aria-hidden="true" />
              ) : (
                <Icon name="check" size={14} />
              )}
              {state.diagnosticsStatus === 'loading' ? t('library.deliveryRunning') : t('library.deliveryRun')}
            </button>
          </div>
          <div className="card__body stack">
            <p className="muted" style={{ margin: 0 }}>
              {t('library.deliveryHint')}
            </p>
            <InlineError error={state.diagnosticsError} />
            {state.diagnostics ? <DeliveryReport report={state.diagnostics} /> : null}
          </div>
        </div>
      ) : null}

      {writable ? (
        <div className="card">
          <div className="card__head">
            <Icon name="upload" />
            <h2 className="grow">{t('library.importTitle')}</h2>
          </div>
          <div className="card__body stack">
            <p className="muted">{t('library.importHint')}</p>
            <div className="row wrap">
              <a className="btn btn--ghost btn--sm" href={`${import.meta.env.BASE_URL}samples/${SAMPLE_FILE}`} download>
                <Icon name="box" size={14} />
                {t('library.downloadSample')}
              </a>
              <button type="button" className="btn btn--outline btn--sm" onClick={copyPrompt}>
                <Icon name="copy" size={14} />
                {t('library.copyPrompt')}
              </button>
            </div>
            <p className="muted" style={{ fontSize: 'var(--text-sm)', margin: 0 }}>
              {t('library.copyPromptHint')}
            </p>
            <div className="row wrap">
              <a className="btn btn--ghost btn--sm" href={`${import.meta.env.BASE_URL}samples/${EXERCISE_SAMPLE_FILE}`} download>
                <Icon name="box" size={14} />
                {t('library.exercisesSample')}
              </a>
              <button type="button" className="btn btn--outline btn--sm" onClick={copyExercisePrompt}>
                <Icon name="copy" size={14} />
                {t('library.copyExercisesPrompt')}
              </button>
            </div>
            <p className="muted" style={{ fontSize: 'var(--text-sm)', margin: 0 }}>
              {t('library.copyExercisesPromptHint')}
            </p>
            <div className="row">
              <input
                ref={input}
                type="file"
                accept=".csv,text/csv"
                className="sr-only"
                aria-label={t('library.chooseFile')}
                onChange={(event) => {
                  const file = event.target.files?.[0];
                  event.target.value = '';
                  if (file) pick(file);
                }}
              />
              <button
                type="button"
                className="btn btn--outline btn--sm"
                disabled={state.previewStatus === 'loading' || state.applying}
                onClick={() => input.current?.click()}
              >
                <Icon name="upload" size={14} />
                {t('library.chooseFile')}
              </button>
              <span className="muted">{fileName ?? t('library.noFileChosen')}</span>
            </div>
            {state.previewStatus === 'loading' ? (
              <span className="row muted" role="status">
                <span className="spinner" aria-hidden="true" />
                {t('library.previewing')}
              </span>
            ) : null}
            {readError ? (
              <span className="field__error" role="alert">
                {readError}
              </span>
            ) : null}
            <InlineError error={state.preview ? null : state.previewError} />
            <InlineError error={state.applyError} />
            {preview ? <PreviewReport preview={preview} /> : null}
            {preview ? (
              <div className="row">
                {state.previewStatus === 'ready' ? (
                  <button
                    type="button"
                    className="btn btn--primary"
                    disabled={!canApply || state.applying}
                    onClick={apply}
                  >
                    {state.applying ? (
                      <span className="spinner" aria-hidden="true" />
                    ) : (
                      <Icon name="check" size={14} />
                    )}
                    {state.applying ? t('library.applying') : t('library.apply')}
                  </button>
                ) : null}
                <button
                  type="button"
                  className="btn btn--outline btn--sm"
                  onClick={() => {
                    dispatch(clearPreview());
                    setText('');
                    setFileName(null);
                    resetInput();
                  }}
                >
                  {t('app.cancel')}
                </button>
              </div>
            ) : null}
          </div>
        </div>
      ) : null}

      <InlineError error={state.mutationError} />

      <ListPanel
        state={state}
        columns={columns}
        emptyText={t('library.empty')}
        emptyIcon="paper"
        onRetry={() => dispatch(fetchSubjects({ limit: 100 }))}
      />

      {state.detailStatus === 'loading' ? (
        <div className="card">
          <div className="card__body">
            <Loading label={t('library.loadingDetail')} />
          </div>
        </div>
      ) : null}
      {state.detailStatus === 'error' ? (
        <div className="card">
          <ErrorState
            error={state.detailError}
            onRetry={() => dispatch(fetchSubject(state.detailId))}
            title={t('library.detailFailed')}
          />
        </div>
      ) : null}
      {state.detail ? (
        <div className="stack">
          <SubjectDetail
            subject={state.detail}
            writable={writable}
            busyId={state.mutatingId}
            catalog={catalog}
            language={language}
            familySaving={state.familySavingId === state.detail.id}
            familyError={state.familyError}
            onFamilyChange={(family) => {
              dispatch(setSubjectFamily({ id: state.detail.id, subject_family: family }))
                .unwrap()
                .then(() => dispatch(toast(t('library.familySaved'), 'success')))
                .catch((error) => dispatch(toast(t('library.familyFailed'), 'danger', error?.code ?? null)));
            }}
            onToggleLesson={(lesson) => toggleLesson(lesson, state.detail)}
            onPublishChanges={(lesson) => publishChanges(lesson, state.detail)}
            onEditLesson={(lesson) => setLessonEditing(lesson)}
            onExercises={(lesson) => setExerciseLesson(lesson)}
            onNewCard={() => setCardEditing({ card: null })}
            onEditCard={(card) => setCardEditing({ card })}
            onImportCards={() => openCards(state.detail)}
            onExport={() => exportSubject(state.detail)}
            exporting={exportingId === state.detail.id}
            onClose={() => dispatch(clearDetail())}
          />
          <ReviewPanel scopeType="subject" scopeId={state.detail.id} />
        </div>
      ) : null}

      {lessonEditing && state.detail ? (
        <LessonPartsEditor
          lesson={lessonEditing}
          subject={state.detail.name}
          catalog={catalog}
          language={language}
          onClose={() => setLessonEditing(null)}
          onSaved={() => {
            setLessonEditing(null);
            dispatch(fetchSubject(state.detail.id));
            dispatch(fetchSubjects({ limit: 100 }));
          }}
          onReload={() => {
            setLessonEditing(null);
            dispatch(fetchSubject(state.detail.id));
          }}
        />
      ) : null}

      {cardEditing && state.detail ? (
        <CardEditor
          subject={state.detail}
          card={cardEditing.card}
          catalog={catalog}
          language={language}
          onClose={() => setCardEditing(null)}
          onSaved={() => {
            setCardEditing(null);
            dispatch(fetchSubject(state.detail.id));
            dispatch(fetchSubjects({ limit: 100 }));
          }}
          onReload={() => {
            setCardEditing(null);
            dispatch(fetchSubject(state.detail.id));
          }}
        />
      ) : null}

      {exerciseLesson ? (
        <LessonExercisesPanel
          lesson={
            state.detail ? findLesson(state.detail, exerciseLesson.id) ?? exerciseLesson : exerciseLesson
          }
          writable={writable}
          catalog={catalog}
          language={language}
          onClose={() => {
            setExerciseLesson(null);
            dispatch(clearExercises());
          }}
          onSaved={() => {
            if (state.detailId) dispatch(fetchSubject(state.detailId));
            dispatch(fetchSubjects({ limit: 100 }));
          }}
        />
      ) : null}

      {cardTarget ? (
        <Modal
          title={t('library.cardsImportTitle')}
          description={t('library.cardsImportHint', { subject: cardTarget.name })}
          onClose={closeCards}
          labelledBy="cards-import-title"
          footer={
            <>
              <button type="button" className="btn btn--ghost" onClick={closeCards}>
                {t('app.cancel')}
              </button>
              {state.cardPreviewStatus === 'ready' ? (
                <button
                  type="button"
                  className="btn btn--primary"
                  disabled={!canApplyCards}
                  onClick={applyCards}
                >
                  {state.cardApplying ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
                  {state.cardApplying ? t('library.applying') : t('library.apply')}
                </button>
              ) : null}
            </>
          }
        >
          <div className="stack">
            <div className="row wrap">
              <a className="btn btn--ghost btn--sm" href={`${import.meta.env.BASE_URL}samples/${CARD_SAMPLE_FILE}`} download>
                <Icon name="box" size={14} />
                {t('library.cardsDownloadSample')}
              </a>
              <button type="button" className="btn btn--outline btn--sm" onClick={copyCardPrompt}>
                <Icon name="copy" size={14} />
                {t('library.cardsCopyPrompt')}
              </button>
            </div>
            <p className="muted" style={{ fontSize: 'var(--text-sm)', margin: 0 }}>
              {t('library.cardsCopyPromptHint')}
            </p>
            <div className="row">
              <input
                ref={cardInput}
                type="file"
                accept=".csv,text/csv"
                className="sr-only"
                aria-label={t('library.cardsChooseFile')}
                onChange={(event) => {
                  const file = event.target.files?.[0];
                  event.target.value = '';
                  if (file) pickCards(file);
                }}
              />
              <button
                type="button"
                className="btn btn--outline btn--sm"
                disabled={state.cardPreviewStatus === 'loading' || state.cardApplying}
                onClick={() => cardInput.current?.click()}
              >
                <Icon name="upload" size={14} />
                {t('library.cardsChooseFile')}
              </button>
              <span className="muted">{cardFileName ?? t('library.noFileChosen')}</span>
            </div>
            {state.cardPreviewStatus === 'loading' ? (
              <span className="row muted" role="status">
                <span className="spinner" aria-hidden="true" />
                {t('library.previewing')}
              </span>
            ) : null}
            {cardReadError ? (
              <span className="field__error" role="alert">
                {cardReadError}
              </span>
            ) : null}
            <InlineError error={state.cardPreview ? null : state.cardPreviewError} />
            <InlineError error={state.cardApplyError} />
            {state.cardPreview ? <PreviewReport preview={state.cardPreview} /> : null}
          </div>
        </Modal>
      ) : null}
    </div>
  );
}

function PreviewReport({ preview }) {
  const { t } = useTranslation();
  const summary = preview.summary ?? {};
  const errors = preview.errors ?? [];
  const warnings = preview.warnings ?? [];
  const exercises = summary.exercises ?? null;
  const exerciseChanges =
    exercises && (exercises.created || exercises.updated || exercises.deleted) ? exercises : null;
  return (
    <div className="stack">
      {preview.summary ? (
        <div className="row wrap" style={{ gap: 8 }}>
          <span className="badge badge--success">
            {t('library.created')}: {summary.created ?? 0}
          </span>
          <span className="badge badge--warning">
            {t('library.updated')}: {summary.updated ?? 0}
          </span>
          <span className="badge">
            {t('library.unchanged')}: {summary.unchanged ?? 0}
          </span>
          <span className="muted">{t('library.rows', { count: summary.total ?? 0 })}</span>
          {exerciseChanges ? (
            <span className="badge badge--info">
              {t('library.exercisesChangedSummary', {
                created: exerciseChanges.created ?? 0,
                updated: exerciseChanges.updated ?? 0,
                deleted: exerciseChanges.deleted ?? 0,
              })}
            </span>
          ) : null}
        </div>
      ) : null}
      {errors.length ? (
        <div className="notice notice--danger" role="alert">
          <Icon name="alert" size={16} />
          <div className="stack">
            <strong>{t('library.errors')}</strong>
            <ul>
              {errors.slice(0, 20).map((error, index) => (
                <li key={index}>
                  {t('library.line', { line: error.line })} — {error.message}
                </li>
              ))}
            </ul>
          </div>
        </div>
      ) : null}
      {warnings.length ? (
        <div className="notice notice--warning">
          <Icon name="flag" size={16} />
          <div className="stack">
            <strong>{t('library.warnings')}</strong>
            <ul>
              {warnings.slice(0, 10).map((warning, index) => (
                <li key={index}>
                  {t('library.line', { line: warning.line })} — {warning.message}
                </li>
              ))}
            </ul>
          </div>
        </div>
      ) : null}
    </div>
  );
}

const DELIVERY_CHECK_LABEL = {
  owner_actor: 'deliveryCheckOwner',
  content_contract: 'deliveryCheckContract',
  text_projection: 'deliveryCheckProjection',
  privacy_projection: 'deliveryCheckPrivacy',
  card_safe_subset: 'deliveryCheckCardSubset',
  storage: 'deliveryCheckStorage',
  published_asset: 'deliveryCheckPublishedAsset',
  active_release: 'deliveryCheckActiveRelease',
  source_references: 'deliveryCheckSourceRefs',
  asset_variants: 'deliveryCheckVariants',
  migration_readiness: 'deliveryCheckMigration',
  client_renderers: 'deliveryCheckRenderers',
};

const DELIVERY_STATUS = {
  pass: { badge: 'success', label: 'deliveryPass' },
  fail: { badge: 'danger', label: 'deliveryFail' },
  warn: { badge: 'warning', label: 'deliveryWarn' },
  skipped: { badge: 'neutral', label: 'deliverySkipped' },
};

function DeliveryReport({ report }) {
  const { t, i18n } = useTranslation();
  const summary = report.summary ?? {};
  const checks = report.checks ?? [];
  const checkedAt = report.checked_at
    ? new Date(report.checked_at).toLocaleString(i18n.language.startsWith('ar') ? 'ar' : 'en-GB')
    : null;
  return (
    <div className="delivery-report stack">
      <div className="row wrap">
        <span className={`badge badge--${report.ok ? 'success' : 'danger'}`}>
          {report.ok ? t('library.deliveryOk') : t('library.deliveryFailed', { count: summary.fail ?? 0 })}
        </span>
        <span className="muted">
          {t('library.deliverySummary', {
            pass: summary.pass ?? 0,
            warn: summary.warn ?? 0,
            fail: summary.fail ?? 0,
            skipped: summary.skipped ?? 0,
          })}
        </span>
        {checkedAt ? (
          <span className="muted mono">
            {t('library.deliveryCheckedAt', { time: checkedAt })}
          </span>
        ) : null}
      </div>
      <ul className="delivery-checks">
        {checks.map((entry) => {
          const meta = DELIVERY_STATUS[entry.status] ?? DELIVERY_STATUS.skipped;
          const label = DELIVERY_CHECK_LABEL[entry.id];
          return (
            <li key={entry.id} className="delivery-checks__item">
              <span className="delivery-checks__name">{label ? t(`library.${label}`) : entry.label}</span>
              <span className={`badge badge--${meta.badge}`}>{t(`library.${meta.label}`)}</span>
              {entry.cause ? <span className="delivery-checks__cause muted">{entry.cause}</span> : null}
            </li>
          );
        })}
      </ul>
    </div>
  );
}

function findLesson(subject, lessonId) {
  for (const unit of subject.units ?? []) {
    const lesson = (unit.lessons ?? []).find((entry) => entry.id === lessonId);
    if (lesson) return lesson;
  }
  return null;
}

function SubjectDetail({
  subject,
  writable,
  busyId,
  catalog,
  language,
  familySaving,
  familyError,
  onFamilyChange,
  onToggleLesson,
  onPublishChanges,
  onEditLesson,
  onExercises,
  onNewCard,
  onEditCard,
  onImportCards,
  onExport,
  exporting,
  onClose,
}) {
  const { t } = useTranslation();
  const [query, setQuery] = useState('');
  const units = subject.units ?? [];
  const cards = subject.cards ?? [];
  const lessonNames = new Map();
  for (const unit of units) {
    for (const lesson of unit.lessons ?? []) lessonNames.set(lesson.id, lesson.name);
  }
  const families = catalog?.subject_families ?? [];
  const formatLabel = (id) => catalogLabelFor(catalog?.study_formats, id, language);
  const typeLabel = (id) => catalogLabelFor(catalog?.block_types, id, language);
  const needle = query.trim().toLowerCase();
  const visibleCards = needle
    ? cards.filter((card) => {
        const summary = cardSummary(card);
        const lessonName = card.lesson_id ? lessonNames.get(card.lesson_id) ?? '' : '';
        return [summary.prompt, summary.answer, summary.hint, lessonName, ...(card.tags ?? [])]
          .join(' ')
          .toLowerCase()
          .includes(needle);
      })
    : cards;

  return (
    <div className="card">
      <div className="card__head row wrap">
        <Icon name="paper" />
        <h2 className="grow">{subject.name}</h2>
        <span className="muted">
          <Ltr>{subject.language}</Ltr> · <Ltr>{subject.academic_year}</Ltr>
        </span>
        <label className="field field--inline" htmlFor="subject-family">
          <span className="field__label">{t('library.subjectFamily')}</span>
          {writable ? (
            <select
              id="subject-family"
              className="select"
              value={subject.subject_family ?? 'general'}
              disabled={familySaving}
              onChange={(event) => onFamilyChange(event.target.value)}
            >
              {families.length ? null : <option value="general">general</option>}
              {families.map((entry) => (
                <option key={entry.id} value={entry.id}>
                  {entry[language] ?? entry.en ?? entry.id}
                </option>
              ))}
            </select>
          ) : (
            <span>{familyLabel(catalog, subject.subject_family, language)}</span>
          )}
        </label>
        {writable ? (
          <button type="button" className="btn btn--outline btn--sm" onClick={onImportCards}>
            <Icon name="tag" size={14} />
            {t('library.cardsImportAction')}
          </button>
        ) : null}
        <button type="button" className="btn btn--outline btn--sm" onClick={onExport} disabled={exporting}>
          <Icon name="download" size={14} />
          {t('library.exportCsv')}
        </button>
        <button type="button" className="btn btn--ghost btn--sm" onClick={onClose} aria-label={t('library.closeDetail')}>
          <Icon name="close" size={14} />
        </button>
      </div>
      <div className="card__body stack">
        <InlineError error={familyError} />
        {units.length === 0 ? <EmptyState text={t('library.noLessons')} icon="paper" /> : null}
        {units.map((unit) => (
          <div key={unit.id} className="stack">
            <div className="row row--between">
              <strong>{unit.name}</strong>
              <span className="muted">{t('library.rows', { count: unit.lessons?.length ?? 0 })}</span>
            </div>
            <div className="table-wrap" style={{ maxHeight: 320 }}>
              <table className="table table--responsive">
                <thead>
                  <tr>
                    <th>{t('library.lesson')}</th>
                    <th>{t('library.structure')}</th>
                    <th>{t('library.cardsCount')}</th>
                    <th>{t('library.exercisesCount')}</th>
                    <th>{t('library.revision')}</th>
                    <th>{t('library.status')}</th>
                    <th>{t('library.updatedAt')}</th>
                    <th />
                  </tr>
                </thead>
                <tbody>
                  {(unit.lessons ?? []).map((lesson) => (
                    <tr key={lesson.id}>
                      <td>{lesson.name}</td>
                      <td>
                        <span
                          className={`badge badge--${(lesson.content_version ?? 0) > 0 ? 'info' : 'neutral'}`}
                        >
                          {(lesson.content_version ?? 0) > 0 ? t('library.structured') : t('library.plain')}
                        </span>
                      </td>
                      <td className="num">{lesson.card_count ?? 0}</td>
                      <td className="num">{lesson.exercise_count ?? 0}</td>
                      <td className="num">{lesson.revision}</td>
                      <td>
                        <span className={`badge badge--${lesson.published ? 'success' : 'warning'}`}>
                          {lesson.published ? t('library.published') : t('library.draft')}
                        </span>
                      </td>
                      <td>
                        <DateCell value={lesson.updated_at} />
                      </td>
                      <td>
                        <span className="row" style={{ gap: 6 }}>
                          <button
                            type="button"
                            className="btn btn--outline btn--sm"
                            onClick={() => onExercises(lesson)}
                          >
                            <Icon name="paper" size={14} />
                            {t('library.exercises')}
                          </button>
                          {writable ? (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              onClick={() => onEditLesson(lesson)}
                            >
                              <Icon name="edit" size={14} />
                              {t('library.editStructure')}
                            </button>
                          ) : null}
                          {writable && lesson.published ? (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              disabled={busyId === lesson.id}
                              onClick={() => onPublishChanges(lesson)}
                            >
                              <Icon name="check" size={14} />
                              {t('library.publishChanges')}
                            </button>
                          ) : null}
                          {writable ? (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              disabled={busyId === lesson.id}
                              onClick={() => onToggleLesson(lesson)}
                            >
                              {lesson.published ? t('library.unpublish') : t('library.publish')}
                            </button>
                          ) : null}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        ))}

        <div className="stack">
          <div className="row row--between wrap">
            <strong className="grow">
              {t('library.cardsCount')} <span className="muted">{cards.length}</span>
            </strong>
            <div className="row" style={{ gap: 8 }}>
              <SearchInput
                value={query}
                onSearch={setQuery}
                placeholder={t('library.cardSearch')}
                label={t('library.cardSearch')}
              />
              {writable ? (
                <button type="button" className="btn btn--primary btn--sm" onClick={onNewCard}>
                  <Icon name="plus" size={14} />
                  {t('library.newCard')}
                </button>
              ) : null}
            </div>
          </div>
          {cards.length === 0 ? (
            <EmptyState text={t('library.cardsEmpty')} icon="tag" />
          ) : visibleCards.length === 0 ? (
            <p className="muted">{t('library.noCardMatches')}</p>
          ) : (
            <div className="table-wrap" style={{ maxHeight: 420 }}>
              <table className="table table--responsive">
                <thead>
                  <tr>
                    <th>{t('library.cardLesson')}</th>
                    <th>{t('library.cardPrompt')}</th>
                    <th>{t('library.cardAnswer')}</th>
                    <th>{t('library.cardTypes')}</th>
                    <th>{t('library.studyFormat')}</th>
                    <th>{t('library.updatedAt')}</th>
                    <th />
                  </tr>
                </thead>
                <tbody>
                  {visibleCards.map((card) => {
                    const summary = cardSummary(card);
                    return (
                      <tr key={card.id}>
                        <td>
                          {card.lesson_id
                            ? (lessonNames.get(card.lesson_id) ?? t('library.subjectCards'))
                            : t('library.subjectCards')}
                        </td>
                        <td>
                          <span className="cell-clamp">{summary.prompt || '—'}</span>
                        </td>
                        <td>
                          <span className="cell-clamp">{summary.answer || '—'}</span>
                        </td>
                        <td>
                          <span className="chip-list">
                            {summary.rich ? (
                              summary.kinds.map((type) => (
                                <span className="badge badge--neutral" key={type}>
                                  {typeLabel(type)}
                                </span>
                              ))
                            ) : (
                              <span className="badge">{t('library.plain')}</span>
                            )}
                          </span>
                        </td>
                        <td>{formatLabel(summary.format)}</td>
                        <td>
                          <DateCell value={card.updated_at} />
                        </td>
                        <td>
                          {writable ? (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              onClick={() => onEditCard(card)}
                            >
                              <Icon name="edit" size={14} />
                              {t('library.editCard')}
                            </button>
                          ) : null}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>

        <SourcesPanel subjectId={subject.id} writable={writable} />
      </div>
    </div>
  );
}
