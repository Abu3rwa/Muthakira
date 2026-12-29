import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch } from '../app/hooks.js';
import { confirmAction, toast } from '../app/feedback.js';
import { checkExercise, saveExercise } from '../features/library/librarySlice.js';
import {
  EXERCISE_LETTERS,
  EXERCISE_LIMITS,
  EXERCISE_TYPES,
  blankExerciseType,
  exerciseDraftBody,
  exerciseDraftIssues,
  newExerciseDraft,
  partLabel,
} from '../lib/libraryContent.js';
import Modal from './Modal.jsx';
import Field from './Field.jsx';
import Icon from './Icon.jsx';
import { InlineError } from './States.jsx';

const KEY_STATUS_IDS = ['official', 'verified', 'generated_verified', 'draft'];

export default function ExerciseEditor({ lesson, exercise = null, catalog, language, onClose, onSaved, onReload }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const [draft, setDraft] = useState(() => newExerciseDraft(exercise));
  const [busy, setBusy] = useState(false);
  const [checking, setChecking] = useState(false);
  const [serverError, setServerError] = useState(null);
  const [checkResult, setCheckResult] = useState(null);
  const [dirty, setDirty] = useState(false);

  const issues = exerciseDraftIssues(draft);
  const parts = lesson.parts ?? [];
  const typeOptions = (catalog?.exercise_types?.length ? catalog.exercise_types : EXERCISE_TYPES.map((id) => ({ id })))
    .filter((entry) => EXERCISE_TYPES.includes(entry.id));
  const statusOptions = catalog?.exercise_key_statuses?.length
    ? catalog.exercise_key_statuses.filter((entry) => KEY_STATUS_IDS.includes(entry.id))
    : KEY_STATUS_IDS.map((id) => ({ id }));
  const openEnded = draft.type === 'short_answer' || draft.type === 'essay';

  const label = (entry, fallbackKey) => {
    if (!entry) return t(fallbackKey);
    return entry[language] ?? entry.en ?? entry.id;
  };
  const typeLabel = (id) =>
    label((catalog?.exercise_types ?? []).find((entry) => entry.id === id), `library.exerciseTypes.${id}`);
  const statusLabel = (id) =>
    label((catalog?.exercise_key_statuses ?? []).find((entry) => entry.id === id), `keyStatus.${id}`);

  const change = (next) => {
    setDraft(next);
    setDirty(true);
    setServerError(null);
    setCheckResult(null);
  };

  const changeType = (type) => change({ ...draft, type, ...blankExerciseType() });

  const patchCriterion = (index, patch) => {
    const criteria = draft.criteria.map((criterion, position) =>
      position === index ? { ...criterion, ...patch } : criterion,
    );
    change({ ...draft, criteria });
  };

  const patchBlank = (index, patch) => {
    const blanks = draft.blanks.map((blank, position) => (position === index ? { ...blank, ...patch } : blank));
    change({ ...draft, blanks });
  };

  const body = (forValidation = false) => {
    const value = exerciseDraftBody(draft);
    if (!exercise) return value;
    if (forValidation) return { ...value, exercise_id: exercise.id };
    return { ...value, expected_content_revision: exercise.content_revision };
  };

  const check = async () => {
    setChecking(true);
    setServerError(null);
    setCheckResult(null);
    try {
      const result = await dispatch(checkExercise({ lessonId: lesson.id, body: body(true) })).unwrap();
      setCheckResult(result);
    } catch (error) {
      setServerError(error);
    } finally {
      setChecking(false);
    }
  };

  const save = async () => {
    setBusy(true);
    setServerError(null);
    try {
      const result = await dispatch(
        saveExercise({ lessonId: lesson.id, exerciseId: exercise?.id ?? null, body: body(false) }),
      ).unwrap();
      dispatch(toast(t('library.exerciseSaved'), 'success'));
      onSaved(result.exercise);
    } catch (error) {
      setServerError(error);
      if (error?.code === 'LIBRARY_EXERCISE_REVISION_CONFLICT') {
        dispatch(toast(t('library.revisionConflict'), 'danger', error.code));
      } else {
        dispatch(toast(t('library.exerciseSaveFailed'), 'danger', error?.code ?? null));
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
      portal
      wide
      title={exercise ? t('library.editExerciseTitle') : t('library.newExerciseTitle')}
      description={t('library.exerciseEditorHint', { lesson: lesson.name })}
      onClose={requestClose}
      labelledBy="exercise-editor-title"
      footer={
        <>
          <span className="muted grow">
            {issues.length
              ? t('library.exerciseIssues', { count: issues.length })
              : t('library.exerciseReady')}
          </span>
          <button type="button" className="btn btn--ghost" disabled={checking || busy} onClick={check}>
            {checking ? <span className="spinner" aria-hidden="true" /> : <Icon name="eye" size={14} />}
            {checking ? t('library.checkingExercise') : t('library.checkExercise')}
          </button>
          <button type="button" className="btn btn--ghost" onClick={requestClose}>
            {t('app.cancel')}
          </button>
          <button type="button" className="btn btn--primary" disabled={busy || issues.length > 0} onClick={save}>
            {busy ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {busy ? t('library.savingExercise') : t('library.saveExercise')}
          </button>
        </>
      }
    >
      <div className="stack">
        {exercise ? (
          <div className="row wrap">
            <span className="badge badge--info">{typeLabel(exercise.type)}</span>
            <span className="muted mono">{t('library.cardRevision', { revision: exercise.content_revision })}</span>
          </div>
        ) : null}

        <div className="block-editor__grid">
          <Field label={t('library.exerciseType')} htmlFor="exercise-type">
            <select
              id="exercise-type"
              className="select"
              value={draft.type}
              onChange={(event) => changeType(event.target.value)}
            >
              {typeOptions.map((entry) => (
                <option key={entry.id} value={entry.id}>
                  {typeLabel(entry.id)}
                </option>
              ))}
            </select>
          </Field>
          <Field label={t('library.keyStatus')} hint={t('library.keyStatusHint')} htmlFor="exercise-key-status">
            <select
              id="exercise-key-status"
              className="select"
              value={draft.key_status}
              onChange={(event) => change({ ...draft, key_status: event.target.value })}
            >
              {statusOptions.map((entry) => (
                <option key={entry.id} value={entry.id}>
                  {statusLabel(entry.id)}
                </option>
              ))}
            </select>
          </Field>
        </div>

        <Field label={t('library.exerciseText')} htmlFor="exercise-text" required>
          <textarea
            id="exercise-text"
            className="textarea"
            rows={3}
            value={draft.text}
            onChange={(event) => change({ ...draft, text: event.target.value })}
          />
        </Field>

        <Field label={t('library.exerciseStimulus')} hint={t('library.exerciseStimulusHint')} htmlFor="exercise-stimulus">
          <textarea
            id="exercise-stimulus"
            className="textarea"
            rows={2}
            value={draft.stimulus_text}
            onChange={(event) => change({ ...draft, stimulus_text: event.target.value })}
          />
        </Field>

        {draft.type === 'mcq' ? (
          <div className="stack">
            <span className="field__label">{t('library.exerciseOptions')}</span>
            {draft.options.map((option, index) => (
              <div className="row" key={index} style={{ gap: 8, alignItems: 'center' }}>
                <label className="checkbox">
                  <input
                    type="radio"
                    name="exercise-key"
                    checked={draft.keyIndex === index}
                    onChange={() => change({ ...draft, keyIndex: index })}
                  />
                  <span className="mono">{EXERCISE_LETTERS[index]}</span>
                </label>
                <input
                  className="input grow"
                  aria-label={t('library.exerciseOptionN', { letter: EXERCISE_LETTERS[index] })}
                  value={option}
                  onChange={(event) => {
                    const options = draft.options.map((value, position) =>
                      position === index ? event.target.value : value,
                    );
                    change({ ...draft, options });
                  }}
                />
              </div>
            ))}
            <span className="field__hint">{t('library.exerciseKeyHint')}</span>
          </div>
        ) : null}

        {draft.type === 'true_false' ? (
          <div className="stack" role="radiogroup" aria-label={t('library.exerciseKey')}>
            <span className="field__label">{t('library.exerciseKey')}</span>
            <div className="row wrap">
              {[true, false].map((value) => (
                <label className="checkbox" key={String(value)}>
                  <input
                    type="radio"
                    name="exercise-key"
                    checked={draft.booleanKey === value}
                    onChange={() => change({ ...draft, booleanKey: value })}
                  />
                  {value ? t('library.trueLabel') : t('library.falseLabel')}
                </label>
              ))}
            </div>
          </div>
        ) : null}

        {draft.type === 'fill_blank' ? (
          <div className="stack">
            <span className="field__label">{t('library.exerciseBlanks')}</span>
            <p className="field__hint" style={{ margin: 0 }}>
              {t('library.exerciseBlankHint')}
            </p>
            {draft.blanks.map((blank, index) => (
              <div className="block-editor" key={index}>
                <div className="block-editor__head">
                  <span className="mono muted grow">
                    {t('library.blankN', { index: index + 1 })}
                  </span>
                  <button
                    type="button"
                    className="icon-btn icon-btn--danger"
                    aria-label={t('library.removeBlank')}
                    disabled={draft.blanks.length <= 1}
                    onClick={() => change({ ...draft, blanks: draft.blanks.filter((_entry, position) => position !== index) })}
                  >
                    <Icon name="close" size={14} />
                  </button>
                </div>
                <div className="block-editor__grid">
                  <Field label={t('library.blankAnswer')} htmlFor={`exercise-blank-${index}`}>
                    <input
                      id={`exercise-blank-${index}`}
                      className="input"
                      value={blank.value}
                      onChange={(event) => patchBlank(index, { value: event.target.value })}
                    />
                  </Field>
                  <Field
                    label={t('library.blankAlternatives')}
                    hint={t('library.blankAlternativesHint')}
                    htmlFor={`exercise-blank-alt-${index}`}
                  >
                    <input
                      id={`exercise-blank-alt-${index}`}
                      className="input"
                      value={blank.alternatives}
                      onChange={(event) => patchBlank(index, { alternatives: event.target.value })}
                    />
                  </Field>
                </div>
              </div>
            ))}
            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={draft.blanks.length >= EXERCISE_LIMITS.blanks}
              onClick={() => change({ ...draft, blanks: [...draft.blanks, { value: '', alternatives: '' }] })}
            >
              <Icon name="plus" size={14} />
              {t('library.addBlank')}
            </button>
          </div>
        ) : null}

        {openEnded ? (
          <div className="stack">
            <Field label={t('library.exerciseModelAnswer')} htmlFor="exercise-model-answer" required>
              <textarea
                id="exercise-model-answer"
                className="textarea"
                rows={2}
                value={draft.model_answer}
                onChange={(event) => change({ ...draft, model_answer: event.target.value })}
              />
            </Field>
            <div className="row row--between wrap">
              <span className="field__label">
                {t('library.exerciseCriteria')}{' '}
                <span className="muted">
                  ({draft.criteria.length}/{EXERCISE_LIMITS.criteriaMax})
                </span>
              </span>
              <button
                type="button"
                className="btn btn--outline btn--sm"
                disabled={draft.criteria.length >= EXERCISE_LIMITS.criteriaMax}
                onClick={() => change({ ...draft, criteria: [...draft.criteria, blankCriterionDraft()] })}
              >
                <Icon name="plus" size={14} />
                {t('library.addCriterion')}
              </button>
            </div>
            <p className="field__hint" style={{ margin: 0 }}>
              {t('library.exerciseCriteriaHint')}
            </p>
            {draft.criteria.map((criterion, index) => (
              <div className="block-editor" key={index}>
                <div className="block-editor__head">
                  <span className="mono muted grow">
                    {t('library.criterionN', { index: index + 1 })}
                  </span>
                  <button
                    type="button"
                    className="icon-btn icon-btn--danger"
                    aria-label={t('library.removeCriterion')}
                    disabled={draft.criteria.length <= EXERCISE_LIMITS.criteriaMin}
                    onClick={() =>
                      change({ ...draft, criteria: draft.criteria.filter((_entry, position) => position !== index) })
                    }
                  >
                    <Icon name="close" size={14} />
                  </button>
                </div>
                <div className="block-editor__grid">
                  <Field label={t('library.criterionText')} htmlFor={`exercise-criterion-${index}`}>
                    <input
                      id={`exercise-criterion-${index}`}
                      className="input"
                      value={criterion.text}
                      onChange={(event) => patchCriterion(index, { text: event.target.value })}
                    />
                  </Field>
                  <Field label={t('library.criterionMarks')} htmlFor={`exercise-criterion-marks-${index}`}>
                    <input
                      id={`exercise-criterion-marks-${index}`}
                      className="input"
                      type="number"
                      min="0.5"
                      step="0.5"
                      value={criterion.marks}
                      onChange={(event) => patchCriterion(index, { marks: event.target.value })}
                    />
                  </Field>
                </div>
                {draft.type === 'short_answer' ? (
                  <div className="stack">
                    <Field
                      label={t('library.criterionPoints')}
                      hint={t('library.criterionPointsHint')}
                      htmlFor={`exercise-points-${index}`}
                    >
                      <textarea
                        id={`exercise-points-${index}`}
                        className="textarea"
                        rows={2}
                        value={criterion.points}
                        onChange={(event) => patchCriterion(index, { points: event.target.value })}
                      />
                    </Field>
                    <div className="block-editor__grid">
                      <Field
                        label={t('library.criterionEquivalents')}
                        hint={t('library.criterionEquivalentsHint')}
                        htmlFor={`exercise-equivalents-${index}`}
                      >
                        <input
                          id={`exercise-equivalents-${index}`}
                          className="input"
                          value={criterion.equivalents}
                          onChange={(event) => patchCriterion(index, { equivalents: event.target.value })}
                        />
                      </Field>
                      <Field label={t('library.criterionPartial')} htmlFor={`exercise-partial-${index}`}>
                        <input
                          id={`exercise-partial-${index}`}
                          className="input"
                          value={criterion.partial}
                          onChange={(event) => patchCriterion(index, { partial: event.target.value })}
                        />
                      </Field>
                    </div>
                  </div>
                ) : (
                  <div className="stack">
                    <Field label={t('library.criterionFull')} htmlFor={`exercise-full-${index}`}>
                      <textarea
                        id={`exercise-full-${index}`}
                        className="textarea"
                        rows={2}
                        value={criterion.full}
                        onChange={(event) => patchCriterion(index, { full: event.target.value })}
                      />
                    </Field>
                    <Field label={t('library.criterionPartial')} htmlFor={`exercise-partial-${index}`}>
                      <textarea
                        id={`exercise-partial-${index}`}
                        className="textarea"
                        rows={2}
                        value={criterion.partial}
                        onChange={(event) => patchCriterion(index, { partial: event.target.value })}
                      />
                    </Field>
                    <Field label={t('library.criterionZero')} htmlFor={`exercise-zero-${index}`}>
                      <textarea
                        id={`exercise-zero-${index}`}
                        className="textarea"
                        rows={2}
                        value={criterion.zero}
                        onChange={(event) => patchCriterion(index, { zero: event.target.value })}
                      />
                    </Field>
                  </div>
                )}
              </div>
            ))}
          </div>
        ) : null}

        <div className="block-editor__grid">
          <Field label={t('library.exerciseMarks')} hint={t('library.exerciseMarksHint')} htmlFor="exercise-marks">
            <input
              id="exercise-marks"
              className="input"
              type="number"
              min="0.5"
              max={EXERCISE_LIMITS.marks}
              step="0.5"
              value={draft.marks}
              onChange={(event) => change({ ...draft, marks: event.target.value })}
            />
          </Field>
          <Field label={t('library.exercisePart')} hint={t('library.exercisePartHint')} htmlFor="exercise-part">
            <select
              id="exercise-part"
              className="select"
              value={draft.part_id}
              onChange={(event) => change({ ...draft, part_id: event.target.value })}
            >
              <option value="">{t('library.noPart')}</option>
              {parts.map((part) => (
                <option key={part.id} value={part.id}>
                  {partLabel(part, catalog, language)}
                </option>
              ))}
            </select>
          </Field>
        </div>

        <div className="block-editor__grid">
          <Field label={t('library.exerciseExternalId')} hint={t('library.exerciseExternalIdHint')} htmlFor="exercise-external-id">
            <input
              id="exercise-external-id"
              className="input"
              value={draft.external_id}
              onChange={(event) => change({ ...draft, external_id: event.target.value })}
            />
          </Field>
          <Field label={t('library.exerciseExplanation')} htmlFor="exercise-explanation">
            <input
              id="exercise-explanation"
              className="input"
              value={draft.explanation}
              onChange={(event) => change({ ...draft, explanation: event.target.value })}
            />
          </Field>
        </div>

        {issues.length ? (
          <div className="notice notice--warning" role="alert">
            <Icon name="alert" />
            <ul style={{ margin: 0, paddingInlineStart: 18 }}>
              {issues.map((issue) => (
                <li key={issue}>{t(`library.validation.${issue}`)}</li>
              ))}
            </ul>
          </div>
        ) : null}

        {checkResult ? (
          checkResult.valid ? (
            <div className="notice notice--success">
              <Icon name="check" />
              <span>{t('library.exerciseCheckPassed')}</span>
            </div>
          ) : (
            <div className="notice notice--danger" role="alert">
              <Icon name="alert" />
              <ul style={{ margin: 0, paddingInlineStart: 18 }}>
                {(checkResult.errors ?? []).map((error, index) => (
                  <li key={index}>
                    {error.field} — {error.message}
                  </li>
                ))}
              </ul>
            </div>
          )
        ) : null}

        {serverError ? (
          <div className="stack">
            <InlineError error={serverError} />
            {serverError.code === 'LIBRARY_EXERCISE_REVISION_CONFLICT' && onReload ? (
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

function blankCriterionDraft() {
  return { text: '', marks: '', points: '', equivalents: '', partial: '', full: '', zero: '' };
}
