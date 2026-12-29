import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { confirmAction, toast } from '../app/feedback.js';
import {
  fetchLessonExercises,
  moveExercises,
  removeExercise,
} from '../features/library/librarySlice.js';
import { exerciseSummary } from '../lib/libraryContent.js';
import Modal from './Modal.jsx';
import Icon from './Icon.jsx';
import ExerciseEditor from './ExerciseEditor.jsx';
import { EmptyState, ErrorState, InlineError, Loading } from './States.jsx';

const KEY_STATUS_TONE = {
  official: 'success',
  verified: 'success',
  generated_verified: 'info',
  draft: 'warning',
};

export default function LessonExercisesPanel({ lesson, writable, catalog, language, onClose, onSaved }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.library);
  const [editing, setEditing] = useState(null);

  const current = state.exerciseLessonId === lesson.id;
  const status = current ? state.exerciseStatus : 'loading';
  const exercises = current ? state.exercises : [];
  const busyId = state.exerciseMutatingId;

  useEffect(() => {
    dispatch(fetchLessonExercises(lesson.id));
  }, [dispatch, lesson.id]);

  const typeLabel = (id) => {
    const entry = (catalog?.exercise_types ?? []).find((item) => item.id === id);
    return entry ? entry[language] ?? entry.en ?? entry.id : t(`library.exerciseTypes.${id}`);
  };
  const statusLabel = (id) => {
    const entry = (catalog?.exercise_key_statuses ?? []).find((item) => item.id === id);
    return entry ? entry[language] ?? entry.en ?? entry.id : t(`keyStatus.${id}`);
  };

  const refresh = () => {
    dispatch(fetchLessonExercises(lesson.id));
    onSaved?.();
  };

  const remove = (exercise) => {
    dispatch(
      confirmAction(
        {
          title: t('library.removeExerciseTitle'),
          body: t('library.removeExerciseBody'),
          confirmLabel: t('library.removeExercise'),
          tone: 'danger',
        },
        async () => {
          try {
            await dispatch(removeExercise(exercise.id)).unwrap();
            dispatch(toast(t('library.exerciseDeleted'), 'success'));
            refresh();
          } catch (error) {
            dispatch(toast(t('library.exerciseDeleteFailed'), 'danger', error?.code ?? null));
          }
        },
      ),
    );
  };

  const move = async (index, delta) => {
    const target = index + delta;
    if (target < 0 || target >= exercises.length) return;
    const ids = exercises.map((exercise) => exercise.id);
    const [moved] = ids.splice(index, 1);
    ids.splice(target, 0, moved);
    try {
      await dispatch(moveExercises({ lessonId: lesson.id, ids })).unwrap();
    } catch (error) {
      dispatch(toast(t('library.exerciseMoveFailed'), 'danger', error?.code ?? null));
    }
  };

  return (
    <Modal
      wide
      title={t('library.exercisesTitle', { lesson: lesson.name })}
      description={t('library.exercisesHint')}
      onClose={onClose}
      labelledBy="lesson-exercises-title"
      footer={
        <button type="button" className="btn btn--ghost" onClick={onClose}>
          {t('app.close')}
        </button>
      }
    >
      <div className="stack">
        <div className="row wrap">
          <span className="badge">{t('library.exercisesCountN', { count: exercises.length })}</span>
          {current && state.exerciseLesson ? (
            <span className="muted mono">
              {t('library.revisionLabel', { revision: state.exerciseLesson.revision })}
            </span>
          ) : null}
          <span className="grow" />
          <a className="btn btn--ghost btn--sm" href={`${import.meta.env.BASE_URL}samples/library_exercises.csv`} download>
            <Icon name="box" size={14} />
            {t('library.exercisesSample')}
          </a>
          {writable ? (
            <button type="button" className="btn btn--primary btn--sm" onClick={() => setEditing({ exercise: null })}>
              <Icon name="plus" size={14} />
              {t('library.newExercise')}
            </button>
          ) : null}
        </div>
        <p className="muted" style={{ margin: 0, fontSize: 'var(--text-sm)' }}>
          {t('library.exercisesCsvHint')}
        </p>

        <InlineError error={state.exerciseMutationError} />

        {status === 'loading' ? (
          <Loading label={t('library.loadingExercises')} />
        ) : status === 'error' ? (
          <ErrorState
            error={state.exerciseError}
            onRetry={() => dispatch(fetchLessonExercises(lesson.id))}
            title={t('library.exercisesFailed')}
          />
        ) : exercises.length === 0 ? (
          <EmptyState text={t('library.exercisesEmpty')} icon="paper" />
        ) : (
          <div className="table-wrap" style={{ maxHeight: 460 }}>
            <table className="table table--responsive">
              <thead>
                <tr>
                  <th>#</th>
                  <th>{t('library.exerciseType')}</th>
                  <th>{t('library.exerciseText')}</th>
                  <th>{t('library.exerciseMarks')}</th>
                  <th>{t('library.keyStatus')}</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {exercises.map((exercise, index) => {
                  const summary = exerciseSummary(exercise);
                  return (
                    <tr key={exercise.id}>
                      <td className="num">{index + 1}</td>
                      <td>{typeLabel(exercise.type)}</td>
                      <td>
                        <span className="cell-clamp">{summary.text || '—'}</span>
                      </td>
                      <td className="num">{summary.marks}</td>
                      <td>
                        <span className={`badge badge--${KEY_STATUS_TONE[summary.keyStatus] ?? 'neutral'}`}>
                          {statusLabel(summary.keyStatus)}
                        </span>
                      </td>
                      <td>
                        <span className="row" style={{ gap: 4 }}>
                          <button
                            type="button"
                            className="icon-btn"
                            aria-label={t('library.moveUp')}
                            title={t('library.moveUp')}
                            disabled={index === 0 || busyId === lesson.id}
                            onClick={() => move(index, -1)}
                          >
                            <Icon name="chevronDown" size={14} style={{ transform: 'rotate(180deg)' }} />
                          </button>
                          <button
                            type="button"
                            className="icon-btn"
                            aria-label={t('library.moveDown')}
                            title={t('library.moveDown')}
                            disabled={index === exercises.length - 1 || busyId === lesson.id}
                            onClick={() => move(index, 1)}
                          >
                            <Icon name="chevronDown" size={14} />
                          </button>
                          {writable ? (
                            <>
                              <button
                                type="button"
                                className="btn btn--outline btn--sm"
                                onClick={() => setEditing({ exercise })}
                              >
                                <Icon name="edit" size={14} />
                                {t('library.editExercise')}
                              </button>
                              <button
                                type="button"
                                className="icon-btn icon-btn--danger"
                                aria-label={t('library.removeExercise')}
                                title={t('library.removeExercise')}
                                disabled={busyId === exercise.id}
                                onClick={() => remove(exercise)}
                              >
                                <Icon name="trash" size={14} />
                              </button>
                            </>
                          ) : null}
                        </span>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {editing ? (
        <ExerciseEditor
          lesson={lesson}
          exercise={editing.exercise}
          catalog={catalog}
          language={language}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null);
            refresh();
          }}
          onReload={() => {
            setEditing(null);
            refresh();
          }}
        />
      ) : null}
    </Modal>
  );
}
