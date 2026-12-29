import { useTranslation } from 'react-i18next';
import Icon from './Icon.jsx';
import Field from './Field.jsx';
import { BLOCK_TYPES, faceRoles, blockIssues, textOf } from '../lib/libraryContent.js';

const splitRow = (value) => String(value ?? '').split('|').map((cell) => cell.trim());

export default function BlockEditor({
  block,
  face = null,
  catalog,
  language,
  index,
  count,
  onChange,
  onRemove,
  onMove,
}) {
  const { t } = useTranslation();
  const data = block.data ?? {};
  const patch = (next) => onChange({ ...block, data: { ...data, ...next } });
  const blockTypes = catalog?.block_types?.length ? catalog.block_types : BLOCK_TYPES.map((id) => ({ id, en: id, ar: id }));
  const roleEntries = catalog?.face_roles?.[face] ?? [];
  const roles = face ? (roleEntries.length ? roleEntries : faceRoles(face, null).map((id) => ({ id, en: id, ar: id }))) : [];
  const issues = blockIssues(block);

  const changeType = (type) => {
    const blank = { ...block, type, data: {} };
    switch (type) {
      case 'quote':
        blank.data = { text: textOf(data.text), attribution: data.attribution ?? '' };
        break;
      case 'math':
        blank.data = { tex: '', plain_text: '' };
        break;
      case 'list':
        blank.data = { ordered: false, items: [''] };
        break;
      case 'table':
        blank.data = { headers: ['', ''], rows: [['', '']], caption: '' };
        break;
      case 'image':
        blank.data = { asset_id: '', alt: '', caption: '' };
        break;
      case 'code':
        blank.data = { code: '', language: '', label: '' };
        break;
      default:
        blank.data = { text: textOf(data.text) };
    }
    onChange(blank);
  };

  return (
    <div className="block-editor">
      <div className="block-editor__head">
        <select
          className="select"
          aria-label={t('library.blockType')}
          value={block.type}
          onChange={(event) => changeType(event.target.value)}
        >
          {blockTypes.map((entry) => (
            <option key={entry.id} value={entry.id}>
              {entry[language] ?? entry.en ?? entry.id}
            </option>
          ))}
        </select>
        {face ? (
          <select
            className="select"
            aria-label={t('library.blockRole')}
            value={block.role ?? ''}
            onChange={(event) => onChange({ ...block, role: event.target.value })}
          >
            {roles.map((entry) => (
              <option key={entry.id} value={entry.id}>
                {entry[language] ?? entry.en ?? entry.id}
              </option>
            ))}
          </select>
        ) : null}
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

      {block.type === 'text' ? (
        <Field label={t('library.blockText')} htmlFor={`${block.id}-text`}>
          <textarea
            id={`${block.id}-text`}
            className="textarea"
            value={textOf(data.text)}
            onChange={(event) => patch({ text: event.target.value })}
            rows={3}
          />
        </Field>
      ) : null}

      {block.type === 'quote' ? (
        <div className="stack">
          <Field label={t('library.blockText')} htmlFor={`${block.id}-text`}>
            <textarea
              className="textarea"
              value={textOf(data.text)}
              onChange={(event) => patch({ text: event.target.value })}
              rows={3}
            />
          </Field>
          <Field label={t('library.quoteAttribution')} htmlFor={`${block.id}-attribution`}>
            <input
              id={`${block.id}-attribution`}
              className="input"
              value={data.attribution ?? ''}
              onChange={(event) => patch({ attribution: event.target.value })}
            />
          </Field>
        </div>
      ) : null}

      {block.type === 'math' ? (
        <div className="block-editor__grid">
          <Field label={t('library.formulaTex')} hint={t('library.formulaTexHint')} htmlFor={`${block.id}-tex`}>
            <input
              id={`${block.id}-tex`}
              className="input mono"
              dir="ltr"
              value={data.tex ?? ''}
              onChange={(event) => patch({ tex: event.target.value })}
            />
          </Field>
          <Field label={t('library.formulaPlain')} htmlFor={`${block.id}-plain`}>
            <input
              id={`${block.id}-plain`}
              className="input"
              value={data.plain_text ?? ''}
              onChange={(event) => patch({ plain_text: event.target.value })}
            />
          </Field>
        </div>
      ) : null}

      {block.type === 'list' ? (
        <div className="stack">
          <Field label={t('library.listItems')} hint={t('library.listItemsHint')} htmlFor={`${block.id}-items`}>
            <textarea
              id={`${block.id}-items`}
              className="textarea"
              value={(data.items ?? []).map(textOf).join('\n')}
              onChange={(event) => patch({ items: event.target.value.split('\n') })}
              rows={4}
            />
          </Field>
          <label className="checkbox" htmlFor={`${block.id}-ordered`}>
            <input
              id={`${block.id}-ordered`}
              type="checkbox"
              checked={Boolean(data.ordered)}
              onChange={(event) => patch({ ordered: event.target.checked })}
            />
            {t('library.listOrdered')}
          </label>
        </div>
      ) : null}

      {block.type === 'table' ? (
        <div className="stack">
          <Field label={t('library.tableHeaders')} htmlFor={`${block.id}-headers`}>
            <input
              id={`${block.id}-headers`}
              className="input"
              value={(data.headers ?? []).map(textOf).join(' | ')}
              onChange={(event) => patch({ headers: splitRow(event.target.value) })}
            />
          </Field>
          <Field label={t('library.tableRows')} hint={t('library.tableRowsHint')} htmlFor={`${block.id}-rows`}>
            <textarea
              id={`${block.id}-rows`}
              className="textarea mono"
              value={(data.rows ?? []).map((row) => (row ?? []).map(textOf).join(' | ')).join('\n')}
              onChange={(event) =>
                patch({ rows: event.target.value.split('\n').map(splitRow) })
              }
              rows={4}
            />
          </Field>
          <Field label={t('library.tableCaption')} htmlFor={`${block.id}-caption`}>
            <input
              id={`${block.id}-caption`}
              className="input"
              value={data.caption ?? ''}
              onChange={(event) => patch({ caption: event.target.value })}
            />
          </Field>
        </div>
      ) : null}

      {block.type === 'image' ? (
        <div className="stack">
          <Field label={t('library.imageAsset')} hint={t('library.imageAssetHint')} htmlFor={`${block.id}-asset`}>
            <input
              id={`${block.id}-asset`}
              className="input mono"
              dir="ltr"
              value={data.asset_id ?? ''}
              onChange={(event) => patch({ asset_id: event.target.value })}
            />
          </Field>
          <Field label={t('library.imageAlt')} htmlFor={`${block.id}-alt`}>
            <input
              id={`${block.id}-alt`}
              className="input"
              value={data.alt ?? ''}
              onChange={(event) => patch({ alt: event.target.value })}
            />
          </Field>
          <Field label={t('library.imageCaption')} htmlFor={`${block.id}-image-caption`}>
            <input
              id={`${block.id}-image-caption`}
              className="input"
              value={data.caption ?? ''}
              onChange={(event) => patch({ caption: event.target.value })}
            />
          </Field>
        </div>
      ) : null}

      {block.type === 'code' ? (
        <div className="stack">
          <div className="block-editor__grid">
            <Field label={t('library.codeLanguage')} htmlFor={`${block.id}-code-language`}>
              <input
                id={`${block.id}-code-language`}
                className="input mono"
                dir="ltr"
                value={data.language ?? ''}
                onChange={(event) => patch({ language: event.target.value })}
              />
            </Field>
            <Field label={t('library.codeLabel')} htmlFor={`${block.id}-code-label`}>
              <input
                id={`${block.id}-code-label`}
                className="input"
                value={data.label ?? ''}
                onChange={(event) => patch({ label: event.target.value })}
              />
            </Field>
          </div>
          <Field label={t('library.codeText')} htmlFor={`${block.id}-code`}>
            <textarea
              id={`${block.id}-code`}
              className="textarea mono"
              dir="ltr"
              value={data.code ?? ''}
              onChange={(event) => patch({ code: event.target.value })}
              rows={4}
            />
          </Field>
        </div>
      ) : null}

      {issues.length ? (
        <div className="block-editor__issues" role="alert">
          {issues.map((key) => (
            <span className="field__error" key={key}>
              {t(`library.validation.${key}`)}
            </span>
          ))}
        </div>
      ) : null}
    </div>
  );
}
