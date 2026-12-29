import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { fetchExam, updateQuestion } from '../features/exams/examsSlice.js';
import { toast } from '../app/feedback.js';
import { formatMarks } from '../lib/format.js';
import Badge from './Badge.jsx';
import Field from './Field.jsx';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';
import { InlineError } from './States.jsx';

const MARK_STEP = 0.5;
const roundMarks = (value) => Math.round(value * 2) / 2;

export function needsRubric(question) {
  const method = question.marking_method ?? null;
  if (method === 'ai_rubric') return true;
  if (question.type === 'short_answer' || question.type === 'essay') return true;
  return question.type === 'language_analysis' && method === 'self_mark';
}

const validMarks = (value) => {
  const number = Number(value);
  return value !== '' && Number.isFinite(number) && number > 0 && Math.abs(number * 2 - Math.round(number * 2)) < 1e-9;
};

const lines = (value) =>
  String(value ?? '')
    .split('\n')
    .map((line) => line.trim())
    .filter(Boolean);

const joinLines = (list) => (list ?? []).join('\n');

function criterionFrom(criterion) {
  return {
    id: criterion.id ?? '',
    text: criterion.text ?? '',
    marks: criterion.marks == null ? '' : String(criterion.marks),
    required_points: joinLines(criterion.required_points),
    acceptable_equivalents: joinLines(criterion.acceptable_equivalents),
    partial_credit: criterion.partial_credit ?? '',
    misconceptions: joinLines(criterion.misconceptions),
    full_credit: criterion.full_credit ?? '',
    zero_credit: criterion.zero_credit ?? '',
  };
}

const emptyCriterion = () => criterionFrom({});

export default function QuestionEditor({ exam, question, onClose }) {
  const { t, i18n } = useTranslation();
  const dispatch = useAppDispatch();
  const saving = useAppSelector((state) => state.exams.detail.saving);

  const kind = question.rubric_kind ?? (question.type === 'essay' ? 'writing' : 'points');
  const withRubric = needsRubric(question);
  const published = exam.status === 'published';

  const [text, setText] = useState(question.text ?? '');
  const [marks, setMarks] = useState(question.marks == null ? '' : String(question.marks));
  const [modelAnswer, setModelAnswer] = useState(question.model_answer ?? '');
  const [explanation, setExplanation] = useState(question.explanation ?? '');
  const [criteria, setCriteria] = useState(() => (question.criteria ?? []).map(criterionFrom));
  const [serverError, setServerError] = useState(null);

  const marksNumber = Number(marks);
  const criteriaSum = roundMarks(criteria.reduce((total, criterion) => total + (Number(criterion.marks) || 0), 0));

  const issues = [];
  if (!text.trim()) issues.push(t('exams.issueTextRequired'));
  if (!validMarks(marks)) issues.push(t('exams.issueMarks'));
  if (withRubric) {
    if (published && !modelAnswer.trim()) issues.push(t('exams.issueModelAnswer'));
    if (!criteria.length) issues.push(t('exams.issueCriteriaEmpty'));
    criteria.forEach((criterion, index) => {
      const n = index + 1;
      if (!criterion.text.trim()) issues.push(t('exams.issueCriterionText', { n }));
      if (!validMarks(criterion.marks)) issues.push(t('exams.issueCriterionMarks', { n }));
      if (kind === 'writing') {
        if (!criterion.full_credit.trim() || !criterion.partial_credit.trim() || !criterion.zero_credit.trim()) {
          issues.push(t('exams.issueWritingGuidance', { n }));
        }
      } else if (!lines(criterion.required_points).length) {
        issues.push(t('exams.issueRequiredPoints', { n }));
      }
    });
    if (criteria.length && validMarks(marks) && Math.abs(criteriaSum - marksNumber) > 0.01) {
      issues.push(
        t('exams.issueSum', {
          sum: formatMarks(criteriaSum, i18n.language),
          marks: formatMarks(marksNumber, i18n.language),
        }),
      );
    }
  }

  const patchCriterion = (index, patch) =>
    setCriteria((current) => current.map((criterion, i) => (i === index ? { ...criterion, ...patch } : criterion)));

  const moveCriterion = (index, delta) =>
    setCriteria((current) => {
      const target = index + delta;
      if (target < 0 || target >= current.length) return current;
      const next = [...current];
      [next[index], next[target]] = [next[target], next[index]];
      return next;
    });

  const removeCriterion = (index) => setCriteria((current) => current.filter((_, i) => i !== index));

  const buildRubric = () => ({
    version: 1,
    kind,
    criteria: criteria.map((criterion) => {
      const entry = { text: criterion.text.trim(), marks: Number(criterion.marks) };
      if (criterion.id) entry.id = criterion.id;
      if (kind === 'writing') {
        entry.full_credit = criterion.full_credit.trim();
        entry.partial_credit = criterion.partial_credit.trim();
        entry.zero_credit = criterion.zero_credit.trim();
        return entry;
      }
      entry.required_points = lines(criterion.required_points);
      const equivalents = lines(criterion.acceptable_equivalents);
      if (equivalents.length) entry.acceptable_equivalents = equivalents;
      if (criterion.partial_credit.trim()) entry.partial_credit = criterion.partial_credit.trim();
      const misconceptions = lines(criterion.misconceptions);
      if (misconceptions.length) entry.misconceptions = misconceptions;
      return entry;
    }),
  });

  const save = async (event) => {
    event.preventDefault();
    if (issues.length || saving) return;
    const payload = {
      id: exam.id,
      questionId: question.id,
      expectedVersion: question.content_version ?? 1,
      text: text.trim(),
      marks: marksNumber,
      explanation: explanation.trim() || null,
    };
    if (withRubric) {
      payload.modelAnswer = modelAnswer.trim() || null;
      payload.rubric = buildRubric();
    }
    setServerError(null);
    try {
      await dispatch(updateQuestion(payload)).unwrap();
      dispatch(toast(t('exams.questionSaved'), 'success'));
      onClose();
    } catch (error) {
      if (error?.status === 409 && error?.code === 'QUESTION_VERSION_CONFLICT') {
        dispatch(fetchExam(exam.id));
        dispatch(toast(t('exams.versionConflict'), 'warning'));
        onClose();
        return;
      }
      setServerError(error);
    }
  };

  return (
    <Modal
      wide
      title={`${t('exams.editQuestion')} · ${question.path}`}
      description={t('exams.editorDescription')}
      onClose={onClose}
      labelledBy="question-editor-title"
      footer={
        <>
          <button type="button" className="btn btn--ghost" onClick={onClose}>
            {t('app.cancel')}
          </button>
          <button type="submit" form="question-editor-form" className="btn btn--primary" disabled={saving || issues.length > 0}>
            {saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {saving ? t('app.saving') : t('app.save')}
          </button>
        </>
      }
    >
      <form id="question-editor-form" className="stack" onSubmit={save} noValidate>
        <InlineError error={serverError} />

        <div className="row wrap" style={{ gap: 'var(--space-2)' }}>
          <Badge tone="neutral" plain>
            {t(`questionType.${question.type}`, { defaultValue: question.type })}
          </Badge>
          {withRubric ? (
            <Badge tone={kind === 'writing' ? 'magenta' : 'info'} plain>
              {kind === 'writing' ? t('exams.rubricWriting') : t('exams.rubricPoints')}
            </Badge>
          ) : null}
          <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
            {t('exams.editorVersion', { version: question.content_version ?? 1 })}
          </span>
        </div>

        <Field label={t('exams.questionText')} required htmlFor="qe-text">
          <textarea
            id="qe-text"
            className="textarea"
            value={text}
            maxLength={10000}
            onChange={(event) => setText(event.target.value)}
          />
        </Field>

        <Field label={t('exams.marks')} required hint={t('exams.marksHint')} htmlFor="qe-marks">
          <input
            id="qe-marks"
            className="input"
            type="number"
            min={0.5}
            step={MARK_STEP}
            value={marks}
            onChange={(event) => setMarks(event.target.value)}
          />
        </Field>

        {withRubric ? (
          <Field
            label={t('exams.modelAnswer')}
            required={published}
            hint={published ? undefined : t('exams.modelAnswerDraftHint')}
            htmlFor="qe-model-answer"
          >
            <textarea
              id="qe-model-answer"
              className="textarea"
              value={modelAnswer}
              maxLength={10000}
              onChange={(event) => setModelAnswer(event.target.value)}
            />
          </Field>
        ) : null}

        <Field label={t('exams.explanation')} htmlFor="qe-explanation">
          <textarea
            id="qe-explanation"
            className="textarea"
            value={explanation}
            maxLength={5000}
            onChange={(event) => setExplanation(event.target.value)}
          />
        </Field>

        {withRubric ? (
          <div className="stack">
            <div className="row row--between wrap">
              <strong>{t('exams.criteria')}</strong>
              <span className={Math.abs(criteriaSum - marksNumber) > 0.01 ? 'field__error' : 'muted'}>
                {t('exams.criteriaTotal', {
                  sum: formatMarks(criteriaSum, i18n.language),
                  marks: validMarks(marks) ? formatMarks(marksNumber, i18n.language) : '—',
                })}
              </span>
            </div>

            {criteria.map((criterion, index) => (
              <div key={index} className="criterion">
                <div className="row row--between">
                  <strong>{t('exams.criterion', { n: index + 1 })}</strong>
                  <div className="row" style={{ gap: 4 }}>
                    <button
                      type="button"
                      className="icon-btn"
                      aria-label={t('exams.moveUp')}
                      disabled={index === 0}
                      onClick={() => moveCriterion(index, -1)}
                    >
                      <Icon name="chevronUp" size={14} />
                    </button>
                    <button
                      type="button"
                      className="icon-btn"
                      aria-label={t('exams.moveDown')}
                      disabled={index === criteria.length - 1}
                      onClick={() => moveCriterion(index, 1)}
                    >
                      <Icon name="chevronDown" size={14} />
                    </button>
                    <button
                      type="button"
                      className="icon-btn"
                      aria-label={t('exams.removeCriterion')}
                      onClick={() => removeCriterion(index)}
                    >
                      <Icon name="trash" size={14} />
                    </button>
                  </div>
                </div>

                <Field label={t('exams.criterionText')} required htmlFor={`qe-c${index}-text`}>
                  <input
                    id={`qe-c${index}-text`}
                    className="input"
                    value={criterion.text}
                    maxLength={1000}
                    onChange={(event) => patchCriterion(index, { text: event.target.value })}
                  />
                </Field>

                <Field label={t('exams.marks')} required htmlFor={`qe-c${index}-marks`}>
                  <input
                    id={`qe-c${index}-marks`}
                    className="input"
                    type="number"
                    min={0.5}
                    step={MARK_STEP}
                    value={criterion.marks}
                    onChange={(event) => patchCriterion(index, { marks: event.target.value })}
                  />
                </Field>

                {kind === 'writing' ? (
                  <>
                    <p className="field__hint">{t('exams.writingGuidanceHint')}</p>
                    <Field label={t('exams.fullCredit')} required htmlFor={`qe-c${index}-full`}>
                      <textarea
                        id={`qe-c${index}-full`}
                        className="textarea"
                        value={criterion.full_credit}
                        maxLength={600}
                        onChange={(event) => patchCriterion(index, { full_credit: event.target.value })}
                      />
                    </Field>
                    <Field label={t('exams.partialCredit')} required htmlFor={`qe-c${index}-partial`}>
                      <textarea
                        id={`qe-c${index}-partial`}
                        className="textarea"
                        value={criterion.partial_credit}
                        maxLength={600}
                        onChange={(event) => patchCriterion(index, { partial_credit: event.target.value })}
                      />
                    </Field>
                    <Field label={t('exams.zeroCredit')} required htmlFor={`qe-c${index}-zero`}>
                      <textarea
                        id={`qe-c${index}-zero`}
                        className="textarea"
                        value={criterion.zero_credit}
                        maxLength={600}
                        onChange={(event) => patchCriterion(index, { zero_credit: event.target.value })}
                      />
                    </Field>
                  </>
                ) : (
                  <>
                    <Field
                      label={t('exams.requiredPoints')}
                      required
                      hint={t('exams.requiredPointsHint')}
                      htmlFor={`qe-c${index}-points`}
                    >
                      <textarea
                        id={`qe-c${index}-points`}
                        className="textarea"
                        value={criterion.required_points}
                        onChange={(event) => patchCriterion(index, { required_points: event.target.value })}
                      />
                    </Field>
                    <Field
                      label={t('exams.acceptableEquivalents')}
                      hint={t('exams.acceptableEquivalentsHint')}
                      htmlFor={`qe-c${index}-equivalents`}
                    >
                      <textarea
                        id={`qe-c${index}-equivalents`}
                        className="textarea"
                        value={criterion.acceptable_equivalents}
                        onChange={(event) => patchCriterion(index, { acceptable_equivalents: event.target.value })}
                      />
                    </Field>
                    <Field
                      label={t('exams.partialCredit')}
                      hint={t('exams.partialCreditHint')}
                      htmlFor={`qe-c${index}-partial`}
                    >
                      <input
                        id={`qe-c${index}-partial`}
                        className="input"
                        value={criterion.partial_credit}
                        maxLength={600}
                        onChange={(event) => patchCriterion(index, { partial_credit: event.target.value })}
                      />
                    </Field>
                    <Field
                      label={t('exams.misconceptions')}
                      hint={t('exams.misconceptionsHint')}
                      htmlFor={`qe-c${index}-misconceptions`}
                    >
                      <textarea
                        id={`qe-c${index}-misconceptions`}
                        className="textarea"
                        value={criterion.misconceptions}
                        onChange={(event) => patchCriterion(index, { misconceptions: event.target.value })}
                      />
                    </Field>
                  </>
                )}
              </div>
            ))}

            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={criteria.length >= 12}
              onClick={() => setCriteria((current) => [...current, emptyCriterion()])}
            >
              <Icon name="plus" size={13} />
              {t('exams.addCriterion')}
            </button>
          </div>
        ) : null}

        {issues.length ? (
          <div className="notice notice--warning" role="alert">
            <Icon name="alert" />
            <div className="grow">
              <strong>{t('exams.editorIssuesTitle')}</strong>
              <ul style={{ margin: 0, paddingInlineStart: 18, listStyle: 'disc' }}>
                {issues.map((issue, index) => (
                  <li key={index}>{issue}</li>
                ))}
              </ul>
            </div>
          </div>
        ) : null}
      </form>
    </Modal>
  );
}