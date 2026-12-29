import { useId, useRef } from 'react';
import { contentDirection, directionOfLanguage, optionLetterAt } from '../../core/bidi.js';
import { useApp } from '../../core/l10n.js';
import { Icon, IconButton, Notice } from '../../ui/index.jsx';
import { RichText, richParts } from '../content/RichText.jsx';
import { splitTable } from '../exams/exams.js';
import { matrixSize, splitBlanks, truthRow } from './answers.js';

/** Room for the server's limit of 4000 characters, counting its own marks. */
const MAX_LENGTH = 3800;

/** One question's answer, in the shape the server marks. `maxLength` is for exercises, which take less. */
export function AnswerInput({ question, ...rest }) {
  const Input = INPUTS[question.type] ?? Line;
  return <Input question={question} {...rest} />;
}

const Unavailable = () => {
  const { t } = useApp();
  return <Notice>{t('structureUnavailable')}</Notice>;
};

/* ------------------------------------------------------------------ choices */

const correctLetters = (key) => new Set((Array.isArray(key) ? key : String(key ?? '').split('||')).map((letter) => String(letter).trim()).filter(Boolean));

function Choices({ question, language, value, onChange, disabled, revealedKey }) {
  const name = useId();
  const many = question.type === 'multi_select';
  const picked = many ? value ?? [] : [value];
  const correct = disabled ? correctLetters(revealedKey) : new Set();
  if (!question.options.length) return <Unavailable />;
  const toggle = (letter) => {
    if (!many) return onChange(letter);
    const next = picked.includes(letter) ? picked.filter((item) => item !== letter) : [...picked, letter];
    return onChange(next.sort((a, b) => question.options.findIndex((_, at) => optionLetterAt(language, at) === a) - question.options.findIndex((_, at) => optionLetterAt(language, at) === b)));
  };
  return (
    <div dir={directionOfLanguage(language)} className="stack stretch gap-xs" role={many ? 'group' : 'radiogroup'}>
      {question.options.map((option, index) => {
        const letter = optionLetterAt(language, index) || String(index + 1);
        const selected = picked.includes(letter);
        const tone = correct.has(letter) ? 'right' : correct.size && selected ? 'wrong' : selected ? 'picked' : '';
        const icon = { right: 'check_circle_rounded', wrong: 'cancel_rounded' }[tone] ?? (many ? (selected ? 'check_box_rounded' : 'check_box_outline_blank_rounded') : (selected ? 'radio_button_checked_filled' : 'radio_button_unchecked_filled'));
        return (
          <label key={letter} className={`choice ${tone} ${disabled ? 'locked' : ''}`}>
            <input className="sr-only" type={many ? 'checkbox' : 'radio'} name={name} checked={selected} disabled={disabled} onChange={() => toggle(letter)} />
            <span className="letter t-label-large">{letter}</span>
            <RichText className="grow t-body-large">{option}</RichText>
            <Icon name={icon} />
          </label>
        );
      })}
    </div>
  );
}

function TrueFalse({ value, onChange, disabled, revealedKey }) {
  const { t } = useApp();
  const name = useId();
  return (
    <div className="row" style={{ gap: 'var(--space-sm)' }} role="radiogroup">
      {[true, false].map((flag) => {
        const known = disabled && typeof revealedKey === 'boolean';
        const tone = known && flag === revealedKey ? 'right' : known && value === flag ? 'wrong' : value === flag ? 'picked' : '';
        return (
          <label key={String(flag)} className={`choice grow t-title-medium ${tone} ${disabled ? 'locked' : ''}`} style={{ justifyContent: 'center' }}>
            <input className="sr-only" type="radio" name={name} checked={value === flag} disabled={disabled} onChange={() => onChange(flag)} />{t(flag ? 'trueLabel' : 'falseLabel')}
          </label>
        );
      })}
    </div>
  );
}

/* ----------------------------------------------------------------- ordering */

function Ordering({ question, language, value, onChange, disabled }) {
  const { t } = useApp();
  const list = useRef(null);
  const order = value ?? [];
  const latest = useRef(order);
  latest.current = order;
  const move = (from, to) => {
    if (to < 0 || to >= latest.current.length || from === to) return;
    const next = [...latest.current];
    next.splice(to, 0, ...next.splice(from, 1));
    latest.current = next;
    onChange(next);
  };
  /** The row follows the finger: it takes the place of whichever row it is over. */
  const drag = (letter) => (event) => {
    event.preventDefault();
    const follow = ({ clientY }) => {
      const boxes = [...list.current.children].map((row) => row.getBoundingClientRect());
      const from = latest.current.indexOf(letter);
      const to = boxes.findIndex((box, index) => (index < from ? clientY < box.top + box.height / 2 : index > from && clientY > box.top + box.height / 2 && (index === boxes.length - 1 || clientY < boxes[index + 1].top + boxes[index + 1].height / 2)));
      if (to >= 0) move(from, to);
    };
    const stop = () => {
      window.removeEventListener('pointermove', follow);
      for (const name of ['pointerup', 'pointercancel']) window.removeEventListener(name, stop);
    };
    window.addEventListener('pointermove', follow);
    for (const name of ['pointerup', 'pointercancel']) window.addEventListener(name, stop);
  };
  const textOf = (letter) => question.options.find((_, index) => optionLetterAt(language, index) === letter) ?? letter;
  if (!order.length) return <Unavailable />;
  return (
    <ol ref={list} dir={directionOfLanguage(language)} className="stack stretch gap-xs">
      {order.map((letter, index) => (
        <li key={letter} className="card row order-row" aria-label={t('orderingItemLabel', { index: index + 1, total: order.length })}>
          <span className="t-title-small muted center" style={{ width: 32 }}>{t('plainNumber', { count: index + 1 })}</span>
          <RichText className="grow t-body-large">{textOf(letter)}</RichText>
          {!disabled && (
            <>
              <IconButton icon="arrow_upward_rounded" label={t('moveUp')} disabled={index === 0} onClick={() => move(index, index - 1)} />
              <IconButton icon="arrow_downward_rounded" label={t('moveDown')} disabled={index === order.length - 1} onClick={() => move(index, index + 1)} />
              <span className="drag-handle muted" onPointerDown={drag(letter)}><Icon name="drag_handle_rounded" /></span>
            </>
          )}
        </li>
      ))}
    </ol>
  );
}

/* ------------------------------------------------------------------ writing */

/** Iphones hide the minus sign on their number keyboard. */
const numberKeys = () => (/iP(hone|ad|od)/.test(navigator.userAgent) ? undefined : 'decimal');

function Line({ question, value, onChange, disabled, maxLength = MAX_LENGTH }) {
  const { t, rtl } = useApp();
  const number = question.type === 'numeric';
  const formula = number || question.type === 'math_expression';
  return (
    <input
      className="answer-box t-body-large" type="text" autoComplete="off" maxLength={maxLength} aria-label={t('yourAnswer')} placeholder={t(number ? 'numericKeyboardHint' : 'answerHintText')}
      dir={formula ? 'ltr' : contentDirection(question.text)} style={formula ? { textAlign: rtl ? 'right' : 'left' } : undefined} inputMode={number ? numberKeys() : undefined} value={value ?? ''} disabled={disabled}
      onChange={(event) => onChange(number ? event.target.value.replace(/[^0-9٠-٩۰-۹+\-−.,٫٬\s]/g, '') : event.target.value)}
    />
  );
}

const Paragraph = ({ question, value, onChange, disabled, maxLength = MAX_LENGTH }) => {
  const { t } = useApp();
  return (
    <textarea
      className={`answer-box ${question.type === 'diacritics' ? 'reading' : 't-body-large'}`} rows={question.type === 'essay' ? 8 : 4} maxLength={maxLength} aria-label={t('yourAnswer')} placeholder={t('answerHintText')}
      dir={contentDirection(question.text)} value={value ?? ''} disabled={disabled} onChange={(event) => onChange(event.target.value)}
    />
  );
};

function Blanks({ question, value, onChange, disabled }) {
  const { t } = useApp();
  const parts = splitBlanks(question.text);
  const count = Math.max(1, parts.length - 1);
  const typed = Array.from({ length: count }, (_, index) => value?.[index] ?? '');
  const field = (index) => (
    <input
      className="blank" type="text" autoComplete="off" maxLength={300} aria-label={`${t('yourAnswer')} ${index + 1}`} placeholder="…" value={typed[index]} disabled={disabled}
      style={{ width: `max(110px, ${typed[index].length + 2}ch)` }} onChange={(event) => onChange(typed.map((text, at) => (at === index ? event.target.value : text)))}
    />
  );
  if (parts.length === 1) return <div className="stack stretch gap-sm"><RichText className="t-body-large prompt">{question.text}</RichText>{field(0)}</div>;
  return (
    <div dir={contentDirection(question.text)} className="content t-body-large blanks">
      {parts.map((part, index) => <span key={index}>{richParts(part)}{index < count && field(index)}</span>)}
    </div>
  );
}

/* -------------------------------------------------------------------- grids */

const Cell = ({ label, ...rest }) => <input className="cell t-body-medium" type="text" autoComplete="off" maxLength={200} aria-label={label} title={label} {...rest} />;

function TableFill({ question, value, onChange, disabled }) {
  const { t } = useApp();
  const { table } = splitTable(question.text);
  if (!table) return <Unavailable />;
  return (
    <div className="grid-scroll" dir={contentDirection(question.text)}><table className="grid t-body-medium">
      <thead><tr>{table.headers.map((header, index) => <th key={index} scope="col"><RichText>{header}</RichText></th>)}</tr></thead>
      <tbody>{table.rows.map((row, at) => (
        <tr key={at}>
          <th scope="row"><RichText>{row[0]}</RichText></th>
          {table.headers.slice(1).map((_, index) => {
            const cell = `${at + 1}.${index + 1}`;
            return <td key={cell}><Cell label={t('cellLabel', { row: at + 1, column: index + 1 })} dir="auto" value={value?.[cell] ?? ''} disabled={disabled} onChange={(event) => onChange({ ...value, [cell]: event.target.value })} /></td>;
          })}
        </tr>
      ))}</tbody>
    </table></div>
  );
}

function Matrix({ question, value, onChange, disabled }) {
  const { t } = useApp();
  const size = matrixSize(question.options);
  if (!size) return <Unavailable />;
  const rows = Array.from({ length: size.rows }, (_, row) => Array.from({ length: size.columns }, (__, column) => String(value?.[row]?.[column] ?? '')));
  return (
    <div className="grid-scroll" dir="ltr"><div className="matrix" style={{ gridTemplateColumns: `repeat(${size.columns}, 72px)` }}>
      {rows.flatMap((row, at) => row.map((text, index) => (
        <Cell key={`${at}.${index}`} label={t('cellLabel', { row: at + 1, column: index + 1 })} inputMode={numberKeys()} style={{ textAlign: 'center' }} value={text} disabled={disabled}
          onChange={(event) => onChange(rows.map((other, r) => other.map((cell, c) => (r === at && c === index ? event.target.value : cell))))} />
      )))}
    </div></div>
  );
}

function TruthTable({ question, value, onChange, disabled }) {
  const { t } = useApp();
  const variables = question.options;
  if (!variables.length || variables.length > 4) return <Unavailable />;
  const outputs = Array.from({ length: 2 ** variables.length }, (_, row) => {
    const saved = value?.[row];
    return saved === null || saved === undefined || saved === '' ? null : String(Number(saved));
  });
  return (
    <div className="grid-scroll" dir="ltr"><table className="grid narrow t-body-medium">
      <thead><tr>{variables.map((name) => <th key={name} scope="col">{name}</th>)}<th scope="col">{t('truthTableOutput')}</th></tr></thead>
      <tbody>{outputs.map((output, row) => (
        <tr key={row}>
          {truthRow(variables.length, row).map((bit, index) => <td key={index}>{bit}</td>)}
          <td><span className="row" style={{ gap: 4 }}>{['1', '0'].map((bit) => (
            <button key={bit} type="button" className="bit t-label-large" aria-pressed={output === bit} aria-label={`${truthRow(variables.length, row).join(' ')}: ${t(bit === '1' ? 'trueLabel' : 'falseLabel')}`} disabled={disabled}
              onClick={() => onChange(outputs.map((old, at) => (at === row ? (old === bit ? null : bit) : old)))}>{bit}</button>
          ))}</span></td>
        </tr>
      ))}</tbody>
    </table></div>
  );
}

const INPUTS = {
  mcq: Choices, matching_item: Choices, multi_select: Choices, true_false: TrueFalse, ordering: Ordering, fill_blank: Blanks, language_analysis: Blanks,
  table_fill: TableFill, matrix_input: Matrix, truth_table: TruthTable, essay: Paragraph, short_answer: Paragraph, diacritics: Paragraph,
};
