import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import {
  ACTIVITY_MAX_HTML_BYTES,
  activityHtmlBytes,
  isActivityHtmlTooLarge,
} from '../lib/activityHtml.js';
import { formatBytes } from '../lib/format.js';
import ActivityFrame from './ActivityFrame.jsx';
import ActivityWebPreview from './ActivityWebPreview.jsx';
import Field from './Field.jsx';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';
import { InlineError } from './States.jsx';

const KINDS = ['map', 'experiment', 'matching', 'fill_in', 'other'];
const LANGUAGES = ['ar', 'en'];
const DIFFICULTIES = ['easy', 'medium', 'hard'];

const initialForm = (activity) => ({
  title: activity?.title ?? '',
  language: activity?.language ?? 'ar',
  kind: activity?.kind ?? 'other',
  difficulty: activity?.difficulty ?? 'medium',
  minutes: activity?.minutes ?? '',
  placement: activity?.subject?.id ? 'subject' : 'general',
  subject_id: activity?.subject?.id ?? '',
  instructions: activity?.instructions ?? '',
  objectives: (activity?.objectives ?? []).join('\n'),
  tags: (activity?.tags ?? []).join(', '),
  access_mode: activity?.selling?.mode ?? 'free',
  price_credits: activity?.selling?.price_credits ?? '',
  duration_days: activity?.selling?.duration_days ?? '',
});

const listOfLines = (value) =>
  String(value ?? '')
    .split(/\n/)
    .map((entry) => entry.trim())
    .filter(Boolean);

const listOfTags = (value) =>
  String(value ?? '')
    .split(',')
    .map((entry) => entry.trim())
    .filter(Boolean);

const ACCEPTED_FILE = /\.html?$/i;

export default function ActivityEditor({
  mode,
  activity,
  subjects,
  currentHtml,
  saving,
  error,
  canManageAccess = false,
  onClose,
  onSubmit,
}) {
  const { t, i18n } = useTranslation();
  const size = (value) => formatBytes(value, i18n.language);
  const [form, setForm] = useState(() => initialForm(activity));
  const [htmlText, setHtmlText] = useState('');
  const [fileName, setFileName] = useState(null);
  const [fileError, setFileError] = useState(null);
  const [showPreview, setShowPreview] = useState(false);
  const [errors, setErrors] = useState({});

  const editing = mode === 'edit';
  const bytes = activityHtmlBytes(htmlText);
  const tooLarge = isActivityHtmlTooLarge(htmlText);
  const previewHtml = htmlText.trim() ? htmlText : editing ? currentHtml : '';
  const existing = editing ? activity : null;

  const set = (key) => (event) => setForm((current) => ({ ...current, [key]: event.target.value }));

  const chooseFile = async (file) => {
    setFileError(null);
    if (!file) {
      setFileName(null);
      setHtmlText('');
      return;
    }
    if (!ACCEPTED_FILE.test(file.name)) {
      setFileError(t('activities.editor.fileType'));
      return;
    }
    try {
      const text = await file.text();
      if (isActivityHtmlTooLarge(text)) {
        setFileError(t('activities.editor.tooLarge', { size: size(activityHtmlBytes(text)), max: size(ACTIVITY_MAX_HTML_BYTES) }));
        return;
      }
      setFileName(file.name);
      setHtmlText(text);
    } catch {
      setFileError(t('activities.editor.fileReadFailed'));
    }
  };

  const submit = (event) => {
    event.preventDefault();
    const next = {};
    if (!form.title.trim()) next.title = t('activities.editor.titleRequired');
    if (!form.instructions.trim()) next.instructions = t('activities.editor.instructionsRequired');
    if (form.placement === 'subject' && !form.subject_id) next.subject_id = t('activities.editor.subjectRequired');
    if (!editing && !htmlText.trim()) next.html = t('activities.editor.htmlRequired');
    if (tooLarge) next.html = t('activities.editor.tooLarge', { size: size(bytes), max: size(ACTIVITY_MAX_HTML_BYTES) });
    if (editing && canManageAccess && form.access_mode === 'paid') {
      const credits = Number(form.price_credits);
      const days = Number(form.duration_days);
      if (!Number.isInteger(credits) || credits < 1) next.price_credits = t('activities.access.priceRequired');
      if (!Number.isInteger(days) || days < 1) next.duration_days = t('activities.access.durationRequired');
    }
    setErrors(next);
    if (Object.keys(next).length) return;

    const minutes = String(form.minutes).trim();
    const access = editing && canManageAccess
      ? {
          access_mode: form.access_mode,
          unlock_cost_credits: form.access_mode === 'paid' ? Number(form.price_credits) : 0,
          access_duration_days: form.access_mode === 'paid' ? Number(form.duration_days) : null,
        }
      : null;
    onSubmit({
      meta: {
        title: form.title.trim(),
        language: form.language,
        instructions: form.instructions.trim(),
        kind: form.kind,
        difficulty: form.difficulty,
        minutes: minutes === '' ? null : Number(minutes),
        objectives: listOfLines(form.objectives),
        tags: listOfTags(form.tags),
        subject_id: form.placement === 'subject' ? form.subject_id : null,
      },
      html: htmlText.trim() ? htmlText : null,
      access,
    });
  };

  return (
    <Modal
      title={editing ? t('activities.editor.editTitle') : t('activities.editor.createTitle')}
      description={editing ? null : t('activities.editor.createHint')}
      onClose={onClose}
      wide
      portal
      footer={(
        <>
          <button type="button" className="btn btn--ghost" onClick={onClose} disabled={saving}>
            {t('app.cancel')}
          </button>
          <button type="submit" form="activity-form" className="btn btn--primary" disabled={saving}>
            {saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {saving ? t('activities.editor.saving') : t('activities.editor.save')}
          </button>
        </>
      )}
    >
      <form id="activity-form" className="stack" onSubmit={submit} noValidate>
        <InlineError error={error} />
        <div className="split split--even">
          <Field label={t('activities.editor.title')} required error={errors.title} htmlFor="activity-title">
            <input
              id="activity-title"
              className="input"
              value={form.title}
              maxLength={200}
              placeholder={t('activities.editor.titlePlaceholder')}
              aria-invalid={Boolean(errors.title)}
              onChange={set('title')}
            />
          </Field>
          <Field label={t('activities.editor.language')} htmlFor="activity-language">
            <select id="activity-language" className="select" value={form.language} onChange={set('language')}>
              {LANGUAGES.map((value) => (
                <option key={value} value={value}>{t(`activities.language.${value}`)}</option>
              ))}
            </select>
          </Field>
          <Field label={t('activities.editor.kind')} htmlFor="activity-kind">
            <select id="activity-kind" className="select" value={form.kind} onChange={set('kind')}>
              {KINDS.map((value) => (
                <option key={value} value={value}>{t(`activities.kind.${value}`)}</option>
              ))}
            </select>
          </Field>
          <Field label={t('activities.editor.difficulty')} htmlFor="activity-difficulty">
            <select id="activity-difficulty" className="select" value={form.difficulty} onChange={set('difficulty')}>
              {DIFFICULTIES.map((value) => (
                <option key={value} value={value}>{t(`activities.difficulty.${value}`)}</option>
              ))}
            </select>
          </Field>
          <Field label={t('activities.editor.minutes')} hint={t('activities.editor.minutesHint')} htmlFor="activity-minutes">
            <input
              id="activity-minutes"
              className="input ltr"
              type="number"
              min="0"
              max="180"
              inputMode="numeric"
              value={form.minutes}
              onChange={set('minutes')}
            />
          </Field>
          <Field label={t('activities.editor.placement')} error={errors.subject_id} htmlFor="activity-placement">
            <select id="activity-placement" className="select" value={form.placement} onChange={set('placement')}>
              <option value="general">{t('activities.editor.placementGeneral')}</option>
              <option value="subject">{t('activities.editor.placementSubject')}</option>
            </select>
          </Field>
        </div>

        {form.placement === 'subject' ? (
          <Field
            label={t('activities.editor.subject')}
            hint={subjects.length ? t('activities.editor.subjectHint') : t('activities.editor.noSubjects')}
            error={errors.subject_id}
            htmlFor="activity-subject"
          >
            <select
              id="activity-subject"
              className="select"
              value={form.subject_id}
              disabled={!subjects.length}
              onChange={set('subject_id')}
            >
              <option value="">{t('activities.editor.chooseSubject')}</option>
              {subjects.map((subject) => (
                <option key={subject.id} value={subject.id}>
                  {subject.name} · {subject.class_level} · {subject.academic_year}
                </option>
              ))}
            </select>
          </Field>
        ) : null}

        <Field label={t('activities.editor.instructions')} required error={errors.instructions} htmlFor="activity-instructions">
          <textarea
            id="activity-instructions"
            className="textarea"
            rows={3}
            maxLength={2000}
            value={form.instructions}
            placeholder={t('activities.editor.instructionsPlaceholder')}
            aria-invalid={Boolean(errors.instructions)}
            onChange={set('instructions')}
          />
        </Field>

        {editing ? (
          <fieldset className="field" style={{ border: 0, padding: 0, margin: 0 }}>
            <legend className="field__label">{t('activities.access.title')}</legend>
            {canManageAccess ? (
              <>
                <div className="split split--even">
                  <Field label={t('activities.access.mode')} htmlFor="activity-access-mode">
                    <select
                      id="activity-access-mode"
                      className="select"
                      value={form.access_mode}
                      onChange={set('access_mode')}
                    >
                      <option value="free">{t('activities.access.modeFree')}</option>
                      <option value="paid">{t('activities.access.modePaid')}</option>
                    </select>
                  </Field>
                  {form.access_mode === 'paid' ? (
                    <>
                      <Field
                        label={t('activities.access.priceLabel')}
                        hint={t('activities.access.priceHint')}
                        error={errors.price_credits}
                        htmlFor="activity-price"
                      >
                        <input
                          id="activity-price"
                          className="input ltr"
                          type="number"
                          min="1"
                          inputMode="numeric"
                          value={form.price_credits}
                          aria-invalid={Boolean(errors.price_credits)}
                          onChange={set('price_credits')}
                        />
                      </Field>
                      <Field
                        label={t('activities.access.durationLabel')}
                        hint={t('activities.access.durationHint')}
                        error={errors.duration_days}
                        htmlFor="activity-duration"
                      >
                        <input
                          id="activity-duration"
                          className="input ltr"
                          type="number"
                          min="1"
                          inputMode="numeric"
                          value={form.duration_days}
                          aria-invalid={Boolean(errors.duration_days)}
                          onChange={set('duration_days')}
                        />
                      </Field>
                    </>
                  ) : null}
                </div>
                <p className="field__hint">{t('activities.access.changeNote')}</p>
              </>
            ) : (
              <>
                <p className="muted">
                  {existing?.selling?.mode === 'paid'
                    ? t('activities.access.readOnlyPaid', {
                        credits: existing.selling.price_credits,
                        days: existing.selling.duration_days,
                      })
                    : t('activities.access.readOnlyFree')}
                </p>
                <p className="field__hint">{t('activities.access.ownerOnly')}</p>
              </>
            )}
          </fieldset>
        ) : null}

        {editing && activity?.id && canManageAccess ? (
          <ActivityWebPreview activityId={activity.id} />
        ) : null}

        <div className="split split--even">
          <Field label={t('activities.editor.objectives')} hint={t('activities.editor.objectivesHint')} htmlFor="activity-objectives">
            <textarea
              id="activity-objectives"
              className="textarea"
              rows={3}
              value={form.objectives}
              onChange={set('objectives')}
            />
          </Field>
          <Field label={t('activities.editor.tags')} hint={t('activities.editor.tagsHint')} htmlFor="activity-tags">
            <textarea id="activity-tags" className="textarea" rows={3} value={form.tags} onChange={set('tags')} />
          </Field>
        </div>

        <fieldset className="field" style={{ border: 0, padding: 0, margin: 0 }}>
          <legend className="field__label">{t('activities.editor.html')}</legend>
          <p className="field__hint">
            {t('activities.editor.htmlHint', { size: size(ACTIVITY_MAX_HTML_BYTES) })}
          </p>
          {existing ? (
            <p className="muted" style={{ margin: '4px 0 8px' }}>
              {t('activities.editor.existingDocument', {
                size: size(existing.html_bytes ?? 0),
                version: existing.html_version ?? 0,
              })}
            </p>
          ) : null}
          {existing && !htmlText ? <p className="field__hint">{t('activities.editor.replaceEmpty')}</p> : null}
          <div className="row" style={{ gap: 10, flexWrap: 'wrap', margin: '6px 0' }}>
            <label className="btn btn--outline btn--sm" style={{ cursor: 'pointer' }}>
              <Icon name="upload" size={14} />
              {t('activities.editor.upload')}
              <input
                type="file"
                accept=".html,.htm,text/html"
                hidden
                onChange={(event) => {
                  const file = event.target.files?.[0];
                  event.target.value = '';
                  chooseFile(file);
                }}
              />
            </label>
            {fileName ? (
              <span className="muted" style={{ fontSize: 'var(--text-sm)' }}>
                {t('activities.editor.fileChosen', { name: fileName, size: size(bytes) })}
              </span>
            ) : null}
            <span className="grow" />
            <button
              type="button"
              className="btn btn--outline btn--sm"
              onClick={() => setShowPreview((value) => !value)}
              disabled={!previewHtml || tooLarge}
            >
              <Icon name="eye" size={14} />
              {showPreview ? t('activities.editor.hidePreview') : t('activities.editor.preview')}
            </button>
          </div>
          <textarea
            className="textarea ltr"
            rows={8}
            value={htmlText}
            placeholder={t('activities.editor.htmlPlaceholder')}
            style={{ fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace', fontSize: 12 }}
            aria-invalid={Boolean(errors.html)}
            onChange={(event) => {
              setFileName(null);
              setFileError(null);
              setHtmlText(event.target.value);
            }}
          />
          <div className="row" style={{ marginTop: 4 }}>
            <span
              className="muted mono"
              style={{ fontSize: 'var(--text-xs)', color: tooLarge ? 'var(--tone-danger-fg)' : undefined }}
            >
              {t('activities.editor.byteCount', {
                size: size(bytes),
                max: size(ACTIVITY_MAX_HTML_BYTES),
              })}
            </span>
          </div>
          {fileError ? <p className="field__error" role="alert">{fileError}</p> : null}
          {errors.html ? <p className="field__error" role="alert">{errors.html}</p> : null}
        </fieldset>

        {showPreview ? (
          <div className="activity-preview">
            <ActivityFrame html={previewHtml} title={t('activities.editor.preview')} />
          </div>
        ) : null}
      </form>
    </Modal>
  );
}
