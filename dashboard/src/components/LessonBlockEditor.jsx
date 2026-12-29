import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import Icon from './Icon.jsx';
import Field from './Field.jsx';
import { blockFields, blockTemplate, fieldLabel } from '../lib/blockDataSchemas.js';
import { textOf } from '../lib/libraryContent.js';
import { CANONICAL_BLOCK_TYPES, canonicalTypeLabel } from '../features/library/canonicalManifest.js';

const typeLabel = (id, language) => canonicalTypeLabel(id, language);

export default function LessonBlockEditor({
  block,
  language = 'en',
  index,
  count,
  onChange,
  onRemove,
  onMove,
  onInvalidChange,
}) {
  const { t } = useTranslation();
  const data = block.data && typeof block.data === 'object' ? block.data : {};

  const patch = (key, value) => {
    const next = { ...data };
    if (value === undefined) delete next[key];
    else next[key] = value;
    onChange({ ...block, data: next });
  };

  const changeType = (type) => {
    const template = blockTemplate(type);
    if ('text' in template && textOf(data.text).trim()) template.text = textOf(data.text);
    onChange({ id: block.id, type, data: template });
  };

  const fields = blockFields(block.type);

  return (
    <div className="block-editor">
      <div className="block-editor__head">
        <select
          className="select"
          aria-label={t('library.blockType')}
          value={block.type}
          onChange={(event) => changeType(event.target.value)}
        >
          {CANONICAL_BLOCK_TYPES.map((entry) => (
            <option key={entry.id} value={entry.id}>
              {typeLabel(entry.id, language)}
            </option>
          ))}
        </select>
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
        <button
          type="button"
          className="icon-btn icon-btn--danger"
          aria-label={t('library.removeBlock')}
          title={t('library.removeBlock')}
          onClick={onRemove}
        >
          <Icon name="close" size={14} />
        </button>
      </div>

      <div className="stack">
        {fields.map((field) => (
          <BlockField
            key={`${block.id}-${field.key}-${block.type}`}
            field={field}
            value={data[field.key]}
            blockId={block.id}
            language={language}
            onPatch={(value) => patch(field.key, value)}
            onInvalidChange={onInvalidChange}
          />
        ))}
      </div>
    </div>
  );
}

function BlockField({ field, value, blockId, language, onPatch, onInvalidChange }) {
  const { t } = useTranslation();
  const id = `${blockId}-${field.key}`;
  const label = fieldLabel(field, language);
  const required = Boolean(field.required);

  if (field.kind === 'json') {
    return (
      <JsonField
        id={id}
        label={label}
        required={required}
        value={value}
        onCommit={onPatch}
        onInvalidChange={onInvalidChange}
      />
    );
  }

  if (field.kind === 'select') {
    return (
      <Field label={label} required={required} htmlFor={id}>
        <select id={id} className="select" value={value ?? field.options[0]} onChange={(event) => onPatch(event.target.value)}>
          {field.options.map((option) => (
            <option key={option} value={option}>
              {option}
            </option>
          ))}
        </select>
      </Field>
    );
  }

  if (field.kind === 'boolean') {
    return (
      <label className="checkbox" htmlFor={id}>
        <input id={id} type="checkbox" checked={Boolean(value)} onChange={(event) => onPatch(event.target.checked)} />
        {label}
      </label>
    );
  }

  if (field.kind === 'lines') {
    return (
      <Field label={label} required={required} hint={t('library.fieldLinesHint')} htmlFor={id}>
        <textarea
          id={id}
          className="textarea mono"
          dir="ltr"
          rows={3}
          value={(Array.isArray(value) ? value : []).join('\n')}
          onChange={(event) => onPatch(event.target.value.split('\n'))}
        />
      </Field>
    );
  }

  if (field.kind === 'textarea') {
    return (
      <Field label={label} required={required} htmlFor={id}>
        <textarea
          id={id}
          className="textarea"
          rows={3}
          value={value ?? ''}
          onChange={(event) => onPatch(event.target.value)}
        />
      </Field>
    );
  }

  if (field.kind === 'number') {
    return (
      <Field label={label} required={required} htmlFor={id}>
        <input
          id={id}
          className="input"
          type="number"
          value={value ?? ''}
          onChange={(event) => {
            const raw = event.target.value;
            onPatch(raw === '' ? undefined : Number(raw));
          }}
        />
      </Field>
    );
  }

  if (field.kind === 'asset') {
    return (
      <Field label={label} required={required} hint={t('library.imageAssetHint')} htmlFor={id}>
        <input
          id={id}
          className="input mono"
          dir="ltr"
          value={value ?? ''}
          onChange={(event) => onPatch(event.target.value.trim() || undefined)}
        />
      </Field>
    );
  }

  return (
    <Field label={label} required={required} htmlFor={id}>
      <input id={id} className="input" value={value ?? ''} onChange={(event) => onPatch(event.target.value)} />
    </Field>
  );
}

function JsonField({ id, label, required, value, onCommit, onInvalidChange }) {
  const { t } = useTranslation();
  const [text, setText] = useState(() => (value === undefined ? '' : JSON.stringify(value, null, 2)));
  const [invalid, setInvalid] = useState(false);
  const notify = useRef(onInvalidChange);
  notify.current = onInvalidChange;

  useEffect(() => {
    notify.current?.(invalid);
  }, [invalid]);

  const handle = (raw) => {
    setText(raw);
    if (!raw.trim()) {
      setInvalid(false);
      onCommit(undefined);
      return;
    }
    try {
      onCommit(JSON.parse(raw));
      setInvalid(false);
    } catch {
      setInvalid(true);
    }
  };

  return (
    <Field
      label={label}
      required={required}
      hint={t('library.fieldJsonHint')}
      error={invalid ? t('library.validation.invalidJson') : undefined}
      htmlFor={id}
    >
      <textarea
        id={id}
        className="textarea mono"
        dir="ltr"
        rows={4}
        value={text}
        onChange={(event) => handle(event.target.value)}
      />
    </Field>
  );
}
