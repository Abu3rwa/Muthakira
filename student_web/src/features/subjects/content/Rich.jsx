import { createElement, memo, useMemo } from 'react';
import { contentDirection } from '../../../core/bidi.js';
import { containsArabic } from '../../../core/digits.js';
import { useApp } from '../../../core/l10n.js';
import { richParts } from '../../content/RichText.jsx';
import { readMath, wordsOfMath } from './math.js';
import { list, textOf } from './text.js';

const draw = (item, key) => (typeof item === 'string' ? item : createElement(item.tag, { key, ...item.attrs, class: undefined, className: item.attrs.class }, ...item.children.map(draw)));

/** A formula drawn by the browser, or its words when it uses something unknown. */
export const Formula = memo(function Formula({ tex, plain, block }) {
  const { t } = useApp();
  const tree = useMemo(() => readMath(tex), [tex]);
  const words = String(plain ?? '').trim() || wordsOfMath(tex);
  if (!tree) return <span className="formula-words"><span dir="auto">{words}</span>{tex && <small className="muted">{t('blockFormulaPlainFallback')}</small>}</span>;
  return <span className="formula" dir="ltr" role="math" aria-label={words}>{createElement('math', { display: block ? 'block' : undefined, dir: 'ltr' }, draw(tree, 0))}</span>;
});

const MARKS = { strong: 'r-strong', em: 'r-em', underline: 'r-underline', highlight: 'r-highlight', superscript: 'r-sup', subscript: 'r-sub' };
export function Run({ run, children = run.text }) {
  if (typeof run.tex === 'string') return <Formula tex={run.tex} plain={run.text} />;
  const names = [...list(run.marks), run.style].map((mark) => MARKS[mark]).filter(Boolean);
  if (['reference', 'note', 'glossary'].includes(run.kind)) names.push('r-pointer');
  return names.length ? <span className={names.join(' ')}>{children}</span> : <>{children}</>;
}

export const runsOf = (value) => (list(value?.runs).length ? list(value.runs).filter((run) => run && typeof run === 'object').map((run) => ({ ...run, text: run.text ?? '' })) : [{ text: textOf(value) }]);

/** Lesson words with their marks, formulas and drawings, in their own direction. */
export function Rich({ value, as: Tag = 'div', className = '', ...rest }) {
  const plain = textOf(value);
  const drawn = /\[\[\s*fig\s*:/i.test(plain);
  return (
    <Tag dir={contentDirection(plain)} className={`content ${/\p{L}/u.test(plain) ? '' : 'follow'} ${className}`} {...rest}>
      {drawn ? richParts(plain) : runsOf(value).map((run, at) => <Run key={at} run={run} />)}
    </Tag>
  );
}

/** Arabic is read in the book's own hand and size, Latin letters in theirs. */
export const readingClass = (sample, compact) => (compact ? 't-body-large roomy' : containsArabic(sample) ? 'reading' : 'reading-latin');
