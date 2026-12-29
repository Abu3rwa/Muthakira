import katex from 'katex';
import Icon from './Icon.jsx';
import { FigureView } from './FigureView.jsx';
import { hasFigureToken, splitFigureTokens } from '../lib/figureTokens.js';
import { scriptureAttributionText, textOf } from '../lib/libraryContent.js';

const ARABIC_ALPHA = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح', 'ط', 'ي', 'ك', 'ل', 'م', 'ن', 'س', 'ع', 'ف', 'ص', 'ق', 'ر', 'ش', 'ت', 'ث', 'خ', 'ذ', 'ض', 'ظ', 'غ'];

const CALLOUT_LABELS = {
  note: 'Note',
  tip: 'Tip',
  remember: 'Remember',
  definition: 'Definition',
  rule: 'Rule',
  warning: 'Warning',
  safety: 'Safety',
  misconception: 'Common misconception',
};

const FIGURE_PURPOSES = {
  photo: 'Photograph',
  illustration: 'Illustration',
  figure: 'Figure',
  facsimile: 'Facsimile',
};

const DIAGRAM_KINDS = {
  flow: 'Flow diagram',
  cycle: 'Cycle',
  hierarchy: 'Hierarchy',
  network: 'Network',
  specialist_figure: 'Specialist figure',
};

const CHART_KINDS = {
  bar: 'Bar chart',
  line: 'Line chart',
  scatter: 'Scatter chart',
  area: 'Area chart',
  pie: 'Pie chart',
};

const DOCUMENT_KINDS = {
  letter: 'Letter',
  form: 'Form',
  primary_source: 'Primary source',
  pdf_excerpt: 'PDF excerpt',
  technical_document: 'Technical document',
  other: 'Other document',
};

const asList = (value) => (Array.isArray(value) ? value : []);

const mediaClock = (value) => {
  const ms = typeof value === 'number' && Number.isFinite(value) ? value : 0;
  const total = Math.max(0, Math.round(ms / 1000));
  const minutes = Math.floor(total / 60);
  const seconds = total % 60;
  return `${minutes}:${String(seconds).padStart(2, '0')}`;
};

const numberText = (value) => {
  if (typeof value !== 'number' || Number.isNaN(value)) return '—';
  return Number.isInteger(value) ? String(value) : String(Math.round(value * 100) / 100);
};

const pointKey = (value) => (typeof value === 'number' ? numberText(value) : String(value ?? '').trim());

function chartRows(data) {
  const series = asList(data.series).map((entry) => ({
    label: textOf(entry.label).trim() || '—',
    points: asList(entry.points),
  }));
  const seen = new Set();
  const raw = [];
  for (const entry of series) {
    for (const point of entry.points) {
      const key = pointKey(point.x);
      if (!key || seen.has(key)) continue;
      seen.add(key);
      raw.push({ key, value: point.x });
    }
  }
  const numeric = raw.length > 0 && raw.every((row) => typeof row.value === 'number');
  const categories = numeric ? raw.sort((a, b) => a.value - b.value) : raw;
  const rows = categories.map(({ key }) => ({
    key,
    values: series.map((entry) => {
      const match = entry.points.find((point) => pointKey(point.x) === key);
      return numberText(match?.y);
    }),
  }));
  const axes = asList(data.axes);
  return {
    series,
    rows,
    xLabel: textOf(axes[0]?.label).trim(),
    yUnit: String(axes[1]?.unit ?? '').trim(),
  };
}

function diagramEdgeText(edge, labels) {
  const from = labels[String(edge.from)] ?? String(edge.from ?? '');
  const to = labels[String(edge.to)] ?? String(edge.to ?? '');
  const arrow = edge.direction === 'both' ? '↔' : edge.direction === 'none' ? '—' : edge.connector === 'line' ? '—' : '→';
  const label = textOf(edge.label).trim();
  return label ? `${from} ${arrow} ${to} (${label})` : `${from} ${arrow} ${to}`;
}

function figureCaption({ assetId, alt, caption, credit, purpose, longDescription, hotspots }) {
  return (
    <>
      {FIGURE_PURPOSES[purpose] ? <span className="blockview__figure-kind">{FIGURE_PURPOSES[purpose]}</span> : null}
      <div className="blockview__image-missing">
        <Icon name="box" size={20} />
        <span>{caption || alt || '—'}</span>
      </div>
      <figcaption>
        {assetId ? <span className="mono muted">{assetId}</span> : null}
        {caption && alt ? <span> · {alt}</span> : null}
        {credit ? <span> · {credit}</span> : null}
      </figcaption>
      {textOf(longDescription).trim() ? (
        <div className="blockview__figure-note">
          <span className="blockview__figure-label">Detailed description</span>
          <p><RichText value={longDescription} /></p>
        </div>
      ) : null}
      {asList(hotspots).length ? (
        <div className="blockview__figure-note">
          <span className="blockview__figure-label">Labelled points</span>
          <ul className="blockview__figure-list">
            {asList(hotspots).map((hotspot, index) => (
              <li key={hotspot.id ?? index}>
                <strong><RichText value={hotspot.label} /></strong>
                {textOf(hotspot.description).trim() ? <> — <RichText value={hotspot.description} /></> : null}
              </li>
            ))}
          </ul>
        </div>
      ) : null}
    </>
  );
}

function listMarker(style, index, start = 1) {
  const number = start + index;
  if (style === 'decimal') return `${number}.`;
  if (style === 'alpha') return `${String.fromCharCode(97 + ((number - 1) % 26))}.`;
  if (style === 'arabic_alpha') return `${ARABIC_ALPHA[(number - 1) % ARABIC_ALPHA.length]}.`;
  return '';
}

function quoteAttribution(value) {
  if (typeof value === 'string') return value.trim();
  if (!value || typeof value !== 'object') return '';
  return [value.author, value.work, value.locator]
    .map((part) => String(part ?? '').trim())
    .filter(Boolean)
    .join(' · ');
}

function runNode(run, key, extraClass = '') {
  if (typeof run.tex === 'string') {
    return <Formula key={key} tex={run.tex} plainText={run.text} display="inline" />;
  }
  const marks = Array.isArray(run.marks) ? run.marks : [];
  const classes = ['blockview__run'];
  if (marks.includes('strong') || run.style === 'strong') classes.push('blockview__run--strong');
  if (marks.includes('em') || run.style === 'em') classes.push('blockview__run--em');
  if (marks.includes('underline')) classes.push('blockview__run--underline');
  if (marks.includes('highlight')) classes.push('blockview__run--highlight');
  if (marks.includes('superscript')) classes.push('blockview__run--sup');
  if (marks.includes('subscript')) classes.push('blockview__run--sub');
  if (run.kind === 'reference' || run.kind === 'note' || run.kind === 'glossary') classes.push('blockview__run--ref');
  if (extraClass) classes.push(extraClass);
  return (
    <span className={classes.join(' ')} key={key}>
      {run.text}
    </span>
  );
}

function RichText({ value }) {
  if (typeof value === 'string') return value;
  if (!value) return null;
  if (!Array.isArray(value.runs) || value.runs.length === 0) return value.text ?? '';
  return value.runs.map((run, index) => runNode(run, index));
}

function richSegments(value) {
  if (!value) return [];
  if (typeof value === 'string') return [{ text: value, run: null }];
  const plain = value.text ?? '';
  if (!Array.isArray(value.runs) || value.runs.length === 0) return [{ text: plain, run: null }];
  const segments = value.runs.map((run) => ({ text: String(run.text ?? ''), run }));
  if (segments.map((segment) => segment.text).join('') !== plain) return [{ text: plain, run: null }];
  return segments;
}

/**
 * A text block that may point at figures. A drawing is block content, so a
 * `<figure>` can never live inside the `<p>`: the text around each token is
 * split into its own paragraph and the figure sits between them.
 */
function TextWithFigures({ value, className = 'blockview__text' }) {
  const plain = typeof value === 'string' ? value : String(value?.text ?? '');
  if (!hasFigureToken(plain)) {
    return (
      <p className={className}>
        <RichText value={value} />
      </p>
    );
  }
  const nodes = [];
  let buffer = '';
  const flush = () => {
    if (buffer.trim()) nodes.push(<p className={className} key={`text-${nodes.length}`}>{buffer}</p>);
    buffer = '';
  };
  for (const part of splitFigureTokens(plain)) {
    if (part.key) {
      flush();
      nodes.push(<FigureView key={`figure-${nodes.length}-${part.key}`} figureKey={part.key} />);
    } else {
      buffer += part.text;
    }
  }
  flush();
  return <>{nodes}</>;
}

/**
 * One KaTeX rendering for block and inline formulas. Unsupported TeX is
 * reported as a repair state with the readable projection instead of showing
 * the source as if it were the finished page.
 */
function Formula({ tex, plainText, display = 'block', label = '' }) {
  const source = String(tex ?? '').trim();
  const readable = String(plainText ?? '').trim();
  let html = '';
  try {
    if (source) {
      html = katex.renderToString(source, {
        displayMode: display === 'block',
        throwOnError: true,
        strict: 'ignore',
        trust: false,
      });
    }
  } catch {
    html = '';
  }
  if (!html) {
    return (
      <span className="blockview__formula-error" role="note">
        {readable || 'Formula needs repair.'}
      </span>
    );
  }
  const body = <span className="blockview__formula-render" dir="ltr" dangerouslySetInnerHTML={{ __html: html }} />;
  if (display === 'inline') return body;
  return (
    <div className="blockview__formula">
      {label.trim() ? <span className="blockview__formula-label">{label}</span> : null}
      {body}
    </div>
  );
}

function ChemicalCharge({ charge }) {
  const magnitude = Number(charge?.magnitude);
  if (!Number.isInteger(magnitude) || magnitude <= 0) return null;
  const sign = charge?.sign === 'negative' ? '−' : '+';
  return <sup>{magnitude === 1 ? sign : `${magnitude}${sign}`}</sup>;
}

function ChemicalTokens({ tokens }) {
  if (!Array.isArray(tokens)) return null;
  return tokens.map((token, index) => {
    if (!token || typeof token !== 'object') return null;
    if (token.kind === 'group') {
      return (
        <span key={index}>
          (<ChemicalTokens tokens={token.tokens} />)
          {Number.isInteger(token.count) ? <sub>{token.count}</sub> : null}
          <ChemicalCharge charge={token.charge} />
        </span>
      );
    }
    return (
      <span key={index}>
        {Number.isInteger(token.isotope) ? <sup>{token.isotope}</sup> : null}
        {token.symbol ?? ''}
        {Number.isInteger(token.count) ? <sub>{token.count}</sub> : null}
        <ChemicalCharge charge={token.charge} />
      </span>
    );
  });
}

function ChemicalCompound({ compound }) {
  if (!compound || typeof compound !== 'object') return null;
  return (
    <span>
      {Number.isInteger(compound.coefficient) ? compound.coefficient : null}
      <ChemicalTokens tokens={compound.tokens} />
      {compound.state ? <sub>({compound.state})</sub> : null}
    </span>
  );
}

function ChemicalCompounds({ compounds }) {
  const list = Array.isArray(compounds) ? compounds : [];
  return list.map((compound, index) => (
    <span key={index}>
      {index > 0 ? ' + ' : null}
      <ChemicalCompound compound={compound} />
    </span>
  ));
}

function ChemistryBody({ data }) {
  const readable = String(data.plain_text ?? '').trim();
  const reaction = (Array.isArray(data.reactants) && data.reactants.length > 0) ||
    (Array.isArray(data.products) && data.products.length > 0);
  let body;
  if (reaction) {
    body = (
      <span className="blockview__reaction">
        <span className="blockview__reaction-side">
          <ChemicalCompounds compounds={data.reactants} />
        </span>
        <span className="blockview__reaction-arrow">
          {textOf(data.conditions_above).trim() ? (
            <span className="blockview__reaction-condition">
              <RichText value={data.conditions_above} />
            </span>
          ) : null}
          <span className="blockview__reaction-sign">{data.arrow === 'forward' ? '→' : '⇌'}</span>
          {textOf(data.conditions_below).trim() ? (
            <span className="blockview__reaction-condition">
              <RichText value={data.conditions_below} />
            </span>
          ) : null}
        </span>
        <span className="blockview__reaction-side">
          <ChemicalCompounds compounds={data.products} />
        </span>
      </span>
    );
  } else if (Array.isArray(data.tokens) && data.tokens.length > 0) {
    body = (
      <span className="blockview__formula-text">
        <ChemicalTokens tokens={data.tokens} />
      </span>
    );
  } else {
    body = <span className="blockview__formula-text">{readable}</span>;
  }
  return (
    <div className="blockview__chemistry" dir="ltr" role="img" aria-label={readable}>
      {body}
    </div>
  );
}

function CompositeSection({ label, children }) {
  return (
    <div className="blockview__composite-section">
      <span className="blockview__composite-label">{label}</span>
      {children}
    </div>
  );
}

function NumberedStep({ number, title, blocks }) {
  return (
    <li className="blockview__step">
      <span className="blockview__step-number" aria-hidden="true">{number}</span>
      <div className="blockview__step-body">
        {textOf(title).trim() ? (
          <p className="blockview__step-title">
            <RichText value={title} />
          </p>
        ) : null}
        <BlockView blocks={Array.isArray(blocks) ? blocks : []} />
      </div>
    </li>
  );
}

function CompositeCard({ icon, label, title, children }) {
  return (
    <section className="blockview__composite">
      <header className="blockview__composite-header">
        <Icon name={icon} size={14} />
        <div className="blockview__composite-headings">
          <span className="blockview__composite-type">{label}</span>
          {textOf(title).trim() ? (
            <p className="blockview__composite-title">
              <RichText value={title} />
            </p>
          ) : null}
        </div>
      </header>
      <div className="blockview__composite-body">{children}</div>
    </section>
  );
}

const SCRIPTURE_LABELS = {
  quran: "Qur'an",
  hadith: 'Hadith',
  biblical_passage: 'Bible passage',
  prayer: 'Prayer',
};

function AnnotatedBody({ data }) {
  const annotations = Array.isArray(data.annotations) ? data.annotations : [];
  const ordered = [...annotations]
    .filter((annotation) => annotation.end > annotation.start)
    .sort((left, right) => left.start - right.start);
  const plain = typeof data.text === 'string' ? data.text : textOf(data.text);
  const inline = data.presentation !== 'linked_notes';
  let body;
  if (!inline || !ordered.length || !plain) {
    body = <RichText value={data.text} />;
  } else {
    const segments = richSegments(data.text);
    const nodes = [];
    let cursor = 0;
    let keySeed = 0;
    const addRange = (from, to, marker) => {
      let offset = 0;
      for (const segment of segments) {
        const segStart = offset;
        const segEnd = offset + segment.text.length;
        offset = segEnd;
        const start = Math.max(from, segStart);
        const end = Math.min(to, segEnd);
        if (end <= start) continue;
        const piece = segment.text.slice(start - segStart, end - segStart);
        keySeed += 1;
        if (segment.run) {
          nodes.push(runNode({ ...segment.run, text: piece }, keySeed, marker ? 'blockview__run--annotated' : ''));
        } else {
          nodes.push(
            <span className={marker ? 'blockview__run blockview__run--annotated' : undefined} key={keySeed}>
              {piece}
            </span>,
          );
        }
      }
      if (marker) {
        nodes.push(
          <sup className="blockview__annotation-ref" key={`marker-${marker}`}>
            {marker}
          </sup>,
        );
      }
    };
    ordered.forEach((annotation, index) => {
      const start = Math.max(0, Math.min(annotation.start, plain.length));
      const end = Math.max(0, Math.min(annotation.end, plain.length));
      if (start < cursor || end <= start) return;
      addRange(cursor, start);
      addRange(start, end, index + 1);
      cursor = end;
    });
    addRange(cursor, plain.length);
    body = nodes;
  }
  return (
    <div className="blockview__annotated">
      <p className="blockview__annotated-text">{body}</p>
      {ordered.length ? (
        <div className="blockview__annotations">
          <span className="blockview__annotations-title">Notes</span>
          {ordered.map((annotation, index) => (
            <div className="blockview__annotation" key={annotation.id}>
              <span className="blockview__annotation-marker">{index + 1}</span>
              <div>
                <p className="blockview__annotation-label">
                  <RichText value={annotation.label} />
                </p>
                <p className="blockview__annotation-explanation">
                  <RichText value={annotation.explanation} />
                </p>
              </div>
            </div>
          ))}
        </div>
      ) : null}
    </div>
  );
}

function ListLevel({ items, style, start = 1, depth = 0 }) {
  const checklist = style === 'checklist';
  return (
    <div className="blockview__list" role="list">
      {items.map((item, index) => {
        const text = item && typeof item === 'object' ? item.text : item;
        const children = item && typeof item === 'object' && Array.isArray(item.children) ? item.children : [];
        return (
          <div className="blockview__list-item" role="listitem" key={item?.id ?? `${depth}-${index}`}>
            <span className="blockview__list-marker" aria-hidden="true">
              {checklist ? <Icon name="checkbox" size={13} /> : listMarker(style, index, depth === 0 ? start : 1) || '\u2022'}
            </span>
            <div className="blockview__list-body">
              <RichText value={text} />
              {children.length ? <ListLevel items={children} style={style} start={1} depth={depth + 1} /> : null}
            </div>
          </div>
        );
      })}
    </div>
  );
}

function calloutBlocks(data) {
  return Array.isArray(data.blocks) ? data.blocks : [];
}

function sourceDestination(target) {
  if (!target || typeof target !== 'object') return '';
  if (target.kind === 'external') return target.domain || 'External source';
  if (target.kind === 'source_page') return target.printed_label || (target.pdf_index ? `PDF page ${target.pdf_index}` : 'Source page');
  return 'Reference inside this book';
}

/**
 * The one renderer used by both editing previews and the student-style card
 * preview, so an author sees what the reader will get: ordering, quote
 * attribution, headings, callouts, glossaries, dialogue, tables, formulas and
 * missing image assets.
 */
export default function BlockView({ blocks }) {
  const list = Array.isArray(blocks) ? blocks : [];
  const safetyRefs = new Set();
  for (const block of list) {
    if (block?.type === 'procedure') {
      for (const id of Array.isArray(block.data?.safety_block_ids) ? block.data.safety_block_ids : []) {
        safetyRefs.add(id);
      }
    }
  }
  const visible = list.filter((block) => !(block.type === 'callout' && safetyRefs.has(block.id)));
  return (
    <div className="blockview">
      {visible.map((block) => (
        <div className={`blockview__item blockview__item--${block.type}`} key={block.id} data-block-type={block.type}>
          <BlockBody block={block} siblings={list} />
        </div>
      ))}
    </div>
  );
}

function BlockBody({ block, siblings }) {
  const data = block.data ?? {};
  switch (block.type) {
    case 'text':
      return <TextWithFigures value={data.text} />;
    case 'figure':
      return <FigureView figureKey={data.figure_key} display={data.display} />;
    case 'heading': {
      const Tag = data.level === 4 ? 'h4' : 'h3';
      return (
        <Tag className="blockview__heading">
          <RichText value={data.text} />
        </Tag>
      );
    }
    case 'quote':
      return (
        <blockquote className={`blockview__quote${data.presentation === 'pull_quote' ? ' blockview__quote--pull' : ''}`}>
          <p>
            <RichText value={data.text} />
          </p>
          {quoteAttribution(data.attribution) ? <cite>— {quoteAttribution(data.attribution)}</cite> : null}
        </blockquote>
      );
    case 'callout': {
      const tone = CALLOUT_LABELS[data.tone] ? data.tone : 'note';
      return (
        <aside className={`blockview__callout blockview__callout--${tone}`}>
          <span className="blockview__callout-label">{CALLOUT_LABELS[tone]}</span>
          {textOf(data.title).trim() ? (
            <p className="blockview__callout-title">
              <RichText value={data.title} />
            </p>
          ) : null}
          <BlockView blocks={calloutBlocks(data)} />
        </aside>
      );
    }
    case 'glossary': {
      const entries = Array.isArray(data.entries) ? data.entries : [];
      return (
        <dl className="blockview__glossary">
          {entries.map((entry) => {
            const meta = [entry.part_of_speech, entry.pronunciation, entry.ipa]
              .map((part) => String(part ?? '').trim())
              .filter(Boolean);
            if (String(entry.root ?? '').trim()) meta.push(`Root: ${String(entry.root).trim()}`);
            if (String(entry.pattern ?? '').trim()) meta.push(`Pattern: ${String(entry.pattern).trim()}`);
            const forms = Array.isArray(entry.forms) ? entry.forms : [];
            return (
              <div className="blockview__glossary-entry" key={entry.id}>
                <dt>
                  <RichText value={entry.term} />
                </dt>
                <dd>
                  {meta.length ? <span className="blockview__glossary-meta">{meta.join(' · ')}</span> : null}
                  <RichText value={entry.meaning} />
                  {forms.length ? (
                    <span className="blockview__glossary-forms">
                      {forms.map((form, index) => (
                        <span className="blockview__chip" key={`${entry.id}-${index}`}>
                          <RichText value={form.value} />
                        </span>
                      ))}
                    </span>
                  ) : null}
                  {textOf(entry.example).trim() ? (
                    <span className="blockview__glossary-example">
                      <RichText value={entry.example} />
                    </span>
                  ) : null}
                </dd>
              </div>
            );
          })}
        </dl>
      );
    }
    case 'dialogue': {
      const speakers = new Map((Array.isArray(data.speakers) ? data.speakers : []).map((speaker) => [speaker.id, textOf(speaker.label)]));
      const turns = Array.isArray(data.turns) ? data.turns : [];
      return (
        <div className="blockview__dialogue">
          {turns.map((turn) => (
            <div className="blockview__turn" key={turn.id}>
              <span className="blockview__speaker">{speakers.get(turn.speaker_id) ?? ''}</span>
              <RichText value={turn.text} />
            </div>
          ))}
        </div>
      );
    }
    case 'footnotes': {
      const notes = Array.isArray(data.notes) ? data.notes : [];
      return (
        <section className="blockview__footnotes" aria-label="Footnotes">
          <span className="blockview__footnotes-title">Footnotes</span>
          {notes.map((note) => (
            <div className="blockview__footnote" key={note.id}>
              <span className="blockview__footnote-label">{note.label}</span>
              <RichText value={note.text} />
            </div>
          ))}
        </section>
      );
    }
    case 'source_link':
      return (
        <div className="blockview__source-link">
          <Icon name="link" size={14} />
          <div>
            <RichText value={data.label} />
            {textOf(data.description).trim() ? <p className="muted">{<RichText value={data.description} />}</p> : null}
            <span className="blockview__source-target">{sourceDestination(data.target)}</span>
          </div>
        </div>
      );
    case 'layout': {
      const primary = Array.isArray(data.primary) ? data.primary : [];
      const secondary = Array.isArray(data.secondary) ? data.secondary : [];
      const label = textOf(data.relationship_label).trim();
      return (
        <div className="blockview__layout">
          <div className="blockview__layout-side">
            <BlockView blocks={primary} />
          </div>
          {label ? <p className="blockview__layout-label">{label}</p> : null}
          <div className="blockview__layout-side">
            <BlockView blocks={secondary} />
          </div>
        </div>
      );
    }
    case 'poetry': {
      const stanzas = Array.isArray(data.stanzas) ? data.stanzas : [];
      const meta = [
        String(data.author ?? '').trim(),
        String(data.meter ?? '').trim() ? `Meter: ${String(data.meter).trim()}` : '',
        String(data.rhyme ?? '').trim() ? `Rhyme: ${String(data.rhyme).trim()}` : '',
      ].filter(Boolean);
      return (
        <div className="blockview__poetry">
          {textOf(data.title).trim() ? (
            <p className="blockview__poetry-title">
              <RichText value={data.title} />
            </p>
          ) : null}
          {meta.length ? <span className="blockview__poetry-meta">{meta.join(' · ')}</span> : null}
          {stanzas.map((stanza) => (
            <div className="blockview__stanza" key={stanza.id}>
              {(Array.isArray(stanza.lines) ? stanza.lines : []).map((line) => (
                <div className={`blockview__verse${line.second ? ' blockview__verse--pair' : ''}`} key={line.id}>
                  <span className="blockview__hemistich">
                    <RichText value={line.first} />
                  </span>
                  {line.second ? (
                    <span className="blockview__hemistich blockview__hemistich--second">
                      <RichText value={line.second} />
                    </span>
                  ) : null}
                  {line.source_number ? <span className="blockview__line-number">{line.source_number}</span> : null}
                </div>
              ))}
            </div>
          ))}
        </div>
      );
    }
    case 'scripture': {
      const translation = data.translation && typeof data.translation === 'object' ? data.translation : {};
      const attribution = scriptureAttributionText(data.attribution);
      const language = translation.language === 'ar' ? 'العربية' : translation.language === 'en' ? 'English' : '';
      return (
        <figure className="blockview__scripture">
          <figcaption>
            <span className="blockview__scripture-label">
              <Icon name="paper" size={14} /> {SCRIPTURE_LABELS[data.kind] ?? 'Passage'}
            </span>
            {attribution ? <span className="blockview__scripture-cite">{attribution}</span> : null}
          </figcaption>
          <div className="blockview__scripture-text">
            <RichText value={data.text} />
          </div>
          {textOf(translation.text).trim() ? (
            <div className="blockview__scripture-translation">
              <span>{['Translation', language].filter(Boolean).join(' · ')}</span>
              <p>
                <RichText value={translation.text} />
              </p>
            </div>
          ) : null}
        </figure>
      );
    }
    case 'annotated_text':
      return <AnnotatedBody data={data} />;
    case 'equation_steps': {
      const steps = Array.isArray(data.steps) ? data.steps : [];
      return (
        <section className="blockview__equation-steps" aria-label="Equation steps">
          <ol>
            {steps.map((step) => (
              <li key={step.id}>
                {String(step.reference_label ?? '').trim() ? (
                  <span className="blockview__equation-ref">{step.reference_label}</span>
                ) : null}
                <Formula tex={step.tex} plainText={step.plain_text} />
                {textOf(step.explanation).trim() ? (
                  <p className="blockview__equation-note">
                    <RichText value={step.explanation} />
                  </p>
                ) : null}
              </li>
            ))}
          </ol>
        </section>
      );
    }
    case 'chemistry':
      return <ChemistryBody data={data} />;
    case 'worked_example': {
      const label = data.variant === 'proof' ? 'Proof' : data.variant === 'case' ? 'Case study' : 'Worked solution';
      const problem = Array.isArray(data.problem) ? data.problem : [];
      const givens = Array.isArray(data.givens) ? data.givens : [];
      const steps = Array.isArray(data.steps) ? data.steps : [];
      const conclusion = Array.isArray(data.conclusion) ? data.conclusion : [];
      const check = Array.isArray(data.check) ? data.check : [];
      return (
        <CompositeCard icon="paper" label={label} title={data.title}>
          {problem.length ? (
            <CompositeSection label="Problem">
              <BlockView blocks={problem} />
            </CompositeSection>
          ) : null}
          {givens.length ? (
            <CompositeSection label="Given">
              <BlockView blocks={givens} />
            </CompositeSection>
          ) : null}
          {steps.length ? (
            <CompositeSection label="Solution steps">
              <ol className="blockview__steps">
                {steps.map((step, index) => (
                  <NumberedStep key={step.id} number={index + 1} title={step.label} blocks={step.blocks} />
                ))}
              </ol>
            </CompositeSection>
          ) : null}
          {conclusion.length ? (
            <CompositeSection label="Conclusion">
              <BlockView blocks={conclusion} />
            </CompositeSection>
          ) : null}
          {check.length ? (
            <CompositeSection label="Check">
              <BlockView blocks={check} />
            </CompositeSection>
          ) : null}
        </CompositeCard>
      );
    }
    case 'procedure': {
      const materials = Array.isArray(data.materials) ? data.materials : [];
      const steps = Array.isArray(data.steps) ? data.steps : [];
      const observations = Array.isArray(data.observations) ? data.observations : [];
      const conclusion = Array.isArray(data.conclusion) ? data.conclusion : [];
      const safetyIds = new Set(Array.isArray(data.safety_block_ids) ? data.safety_block_ids : []);
      const safety = (Array.isArray(siblings) ? siblings : []).filter(
        (sibling) => safetyIds.has(sibling.id) && sibling.type !== 'procedure',
      );
      return (
        <CompositeCard icon="box" label="Procedure" title={data.title}>
          {materials.length ? (
            <CompositeSection label="Materials">
              <ul className="blockview__materials">
                {materials.map((material, index) => (
                  <li key={index}>
                    <RichText value={material} />
                  </li>
                ))}
              </ul>
            </CompositeSection>
          ) : null}
          {safety.length ? (
            <CompositeSection label="Safety">
              <BlockView blocks={safety} />
            </CompositeSection>
          ) : null}
          {steps.length ? (
            <CompositeSection label="Procedure">
              <ol className="blockview__steps">
                {steps.map((step, index) => (
                  <NumberedStep
                    key={step.id}
                    number={String(step.source_number ?? '').trim() || index + 1}
                    title={step.title}
                    blocks={step.blocks}
                  />
                ))}
              </ol>
            </CompositeSection>
          ) : null}
          {observations.length ? (
            <CompositeSection label="Observations">
              <BlockView blocks={observations} />
            </CompositeSection>
          ) : null}
          {conclusion.length ? (
            <CompositeSection label="Conclusion">
              <BlockView blocks={conclusion} />
            </CompositeSection>
          ) : null}
        </CompositeCard>
      );
    }
    case 'math':
      return (
        <div className="blockview__math">
          <Formula
            tex={data.tex}
            plainText={data.plain_text}
            display={data.display === 'inline' ? 'inline' : 'block'}
            label={String(data.label ?? '').trim()}
          />
        </div>
      );
    case 'list': {
      const items = Array.isArray(data.items) ? data.items : [];
      const style = typeof data.style === 'string' ? data.style : data.ordered ? 'decimal' : 'bullet';
      const start = Number.isInteger(data.start) && data.start > 0 ? data.start : 1;
      return <ListLevel items={items} style={style} start={start} />;
    }
    case 'table': {
      const legacyHeaders = Array.isArray(data.headers) ? data.headers : null;
      const typedColumns = Array.isArray(data.columns) ? data.columns : [];
      const headerRows = Array.isArray(data.header_rows) ? data.header_rows.filter(Array.isArray) : [];
      const effectiveHeaderRows = headerRows.length
        ? headerRows
        : legacyHeaders
          ? [legacyHeaders]
          : typedColumns.length
            ? [typedColumns.map((column) => column.label)]
            : [];
      const rows = (Array.isArray(data.rows) ? data.rows : []).map((row) =>
        row && Array.isArray(row.cells) ? row.cells : Array.isArray(row) ? row : [],
      );
      const cellData = (cell) => (cell && typeof cell === 'object' && !Array.isArray(cell) ? cell : {});
      const cellValue = (cell) => (cell && typeof cell === 'object' && !Array.isArray(cell) ? cell.text : cell);
      const alignFor = (index) => {
        const align = typedColumns[index]?.align;
        return align === 'center' || align === 'end' || align === 'start' ? align : undefined;
      };
      if (!effectiveHeaderRows.length) return <p className="muted">{textOf(data.caption)}</p>;
      return (
        <div className="blockview__table-wrap">
          <table className="blockview__table">
            {textOf(data.caption).trim() ? <caption>{textOf(data.caption)}</caption> : null}
            <thead>
              {effectiveHeaderRows.map((row, rowIndex) => (
                <tr key={`head-${rowIndex}`}>
                  {row.map((cell, cellIndex) => (
                    <th
                      key={cellIndex}
                      colSpan={cellData(cell).colspan}
                      rowSpan={cellData(cell).rowspan}
                      scope={cellData(cell).scope ?? 'col'}
                      style={{ textAlign: alignFor(cellIndex) }}
                    >
                      <RichText value={cellValue(cell)} />
                    </th>
                  ))}
                </tr>
              ))}
            </thead>
            <tbody>
              {rows.map((row, rowIndex) => (
                <tr key={`row-${rowIndex}`}>
                  {row.map((cell, cellIndex) => {
                    const header = cellData(cell).header === true;
                    const Tag = header ? 'th' : 'td';
                    return (
                      <Tag
                        key={cellIndex}
                        colSpan={cellData(cell).colspan}
                        rowSpan={cellData(cell).rowspan}
                        scope={header ? cellData(cell).scope ?? 'row' : undefined}
                        style={{ textAlign: alignFor(cellIndex) }}
                      >
                        <RichText value={cellValue(cell)} />
                      </Tag>
                    );
                  })}
                </tr>
              ))}
            </tbody>
          </table>
          {(Array.isArray(data.notes) ? data.notes : []).map((note, index) =>
            textOf(note).trim() ? (
              <p className="blockview__table-note" key={index}>
                <RichText value={note} />
              </p>
            ) : null,
          )}
        </div>
      );
    }
    case 'image':
      return (
        <figure className="blockview__image">
          {figureCaption({
            assetId: data.asset_id,
            alt: data.alt,
            caption: textOf(data.caption).trim(),
            credit: String(data.credit ?? '').trim(),
            purpose: data.purpose,
            longDescription: data.long_description,
            hotspots: data.hotspots,
          })}
        </figure>
      );
    case 'audio': {
      const cues = asList(data.cues);
      const duration = mediaClock(data.duration_ms);
      return (
        <div className="blockview__figure blockview__media">
          <span className="blockview__figure-kind">Audio</span>
          {textOf(data.title).trim() ? (
            <p className="blockview__figure-title"><RichText value={data.title} /></p>
          ) : null}
          <div className="blockview__image-missing">
            <Icon name="box" size={20} />
            <span className="mono muted">{data.asset_id || '—'}</span>
            {duration !== '0:00' ? <span className="muted">· {duration}</span> : null}
          </div>
          <div className="blockview__figure-note">
            <span className="blockview__figure-label">Transcript</span>
            <p><RichText value={data.transcript} /></p>
          </div>
          {cues.length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Cues</span>
              <ul className="blockview__figure-list">
                {cues.map((cue, index) => (
                  <li key={cue.id ?? index}>
                    <span className="mono muted">{mediaClock(cue.start_ms)}</span> <RichText value={cue.text} />
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
          {String(data.attribution ?? '').trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Source</span> {String(data.attribution).trim()}
            </p>
          ) : null}
        </div>
      );
    }
    case 'video': {
      const duration = mediaClock(data.duration_ms);
      return (
        <div className="blockview__figure blockview__media">
          <span className="blockview__figure-kind">Video</span>
          {textOf(data.title).trim() ? (
            <p className="blockview__figure-title"><RichText value={data.title} /></p>
          ) : null}
          <div className="blockview__image-missing">
            <Icon name="box" size={20} />
            <span className="mono muted">{data.asset_id || '—'}</span>
            {duration !== '0:00' ? <span className="muted">· {duration}</span> : null}
          </div>
          {String(data.poster_asset_id ?? '').trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Poster</span>{' '}
              <span className="mono muted">{data.poster_asset_id}</span>
            </p>
          ) : null}
          <div className="blockview__figure-note">
            <span className="blockview__figure-label">Transcript</span>
            <p><RichText value={data.transcript} /></p>
          </div>
          {String(data.captions_asset_id ?? '').trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Captions</span>{' '}
              <span className="mono muted">{data.captions_asset_id}</span>
            </p>
          ) : null}
          {String(data.attribution ?? '').trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Source</span> {String(data.attribution).trim()}
            </p>
          ) : null}
        </div>
      );
    }
    case 'gallery': {
      const items = asList(data.items);
      const grid = data.presentation === 'grid';
      return (
        <div className={`blockview__gallery${grid ? ' blockview__gallery--grid' : ''}`}>
          {items.map((item, index) => (
            <figure className="blockview__image" key={item.asset_id ?? index}>
              {figureCaption({
                assetId: item.asset_id,
                alt: item.alt,
                caption: textOf(item.caption).trim(),
                credit: String(item.credit ?? '').trim(),
                purpose: item.purpose,
                longDescription: item.long_description,
                hotspots: item.hotspots,
              })}
            </figure>
          ))}
        </div>
      );
    }
    case 'diagram': {
      const nodes = asList(data.nodes);
      const labels = Object.fromEntries(nodes.map((node) => [String(node.id), textOf(node.label).trim()]));
      return (
        <div className="blockview__figure">
          <span className="blockview__figure-kind">{DIAGRAM_KINDS[data.kind] ?? 'Diagram'}</span>
          {String(data.alt ?? '').trim() ? <p className="blockview__figure-lead">{data.alt}</p> : null}
          {data.representation === 'asset' && data.asset_id ? (
            <div className="blockview__image-missing">
              <Icon name="box" size={20} />
              <span className="mono muted">{data.asset_id}</span>
            </div>
          ) : null}
          {nodes.length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Elements</span>
              <ul className="blockview__figure-list">
                {nodes.map((node, index) => (
                  <li key={node.id ?? index}><RichText value={node.label} /></li>
                ))}
              </ul>
            </div>
          ) : null}
          {asList(data.edges).length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Connections</span>
              <ul className="blockview__figure-list">
                {asList(data.edges).map((edge, index) => (
                  <li key={edge.id ?? index}>{diagramEdgeText(edge, labels)}</li>
                ))}
              </ul>
            </div>
          ) : null}
          {textOf(data.long_description).trim() ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Diagram description</span>
              <p><RichText value={data.long_description} /></p>
            </div>
          ) : null}
        </div>
      );
    }
    case 'chart': {
      const model = chartRows(data);
      return (
        <div className="blockview__figure">
          <span className="blockview__figure-kind">{CHART_KINDS[data.kind] ?? 'Chart'}</span>
          {textOf(data.title).trim() ? (
            <p className="blockview__figure-title"><RichText value={data.title} /></p>
          ) : null}
          <div className="blockview__table-wrap">
            <table className="blockview__table">
              <thead>
                <tr>
                  <th>{model.xLabel || 'Category'}</th>
                  {model.series.map((entry) => (
                    <th key={entry.label}>{model.yUnit ? `${entry.label} (${model.yUnit})` : entry.label}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {model.rows.map((row) => (
                  <tr key={row.key}>
                    <td>{row.key}</td>
                    {row.values.map((value, index) => (
                      <td key={index}>{value}</td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {data.legend ? (
            <div className="blockview__figure-legend">
              {model.series.map((entry) => (
                <span key={entry.label}>{entry.label}</span>
              ))}
            </div>
          ) : null}
          {textOf(data.data_description).trim() ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">About this chart</span>
              <p><RichText value={data.data_description} /></p>
            </div>
          ) : null}
        </div>
      );
    }
    case 'map': {
      const scale = data.scale ?? {};
      const scaleValue = typeof scale.value === 'number' ? numberText(scale.value) : '';
      return (
        <div className="blockview__figure">
          <span className="blockview__figure-kind">Map</span>
          {textOf(data.title).trim() ? (
            <p className="blockview__figure-title"><RichText value={data.title} /></p>
          ) : null}
          <div className="blockview__image-missing">
            <Icon name="box" size={20} />
            <span className="mono muted">{data.asset_id || '—'}</span>
          </div>
          {String(data.alt ?? '').trim() ? <p className="blockview__figure-lead">{data.alt}</p> : null}
          {asList(data.legend).length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Map key</span>
              <ul className="blockview__figure-list">
                {asList(data.legend).map((entry, index) => (
                  <li key={entry.id ?? index}>
                    <RichText value={entry.label} />
                    {entry.symbol_asset_id ? <span className="mono muted"> · {entry.symbol_asset_id}</span> : null}
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
          {scaleValue || textOf(scale.label).trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Scale</span>{' '}
              {scaleValue ? `${scaleValue} ${String(scale.unit ?? '').trim()}` : textOf(scale.label)}
            </p>
          ) : null}
          {textOf(data.orientation_note).trim() ? (
            <p className="blockview__figure-note">
              <span className="blockview__figure-label">Orientation</span> <RichText value={data.orientation_note} />
            </p>
          ) : null}
          {asList(data.hotspots).length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Places</span>
              <ul className="blockview__figure-list">
                {asList(data.hotspots).map((hotspot, index) => (
                  <li key={hotspot.id ?? index}>
                    <strong><RichText value={hotspot.label} /></strong>
                    {textOf(hotspot.description).trim() ? <> — <RichText value={hotspot.description} /></> : null}
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
          {textOf(data.long_description).trim() ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Map description</span>
              <p><RichText value={data.long_description} /></p>
            </div>
          ) : null}
        </div>
      );
    }
    case 'timeline':
      return (
        <div className="blockview__figure">
          <span className="blockview__figure-kind">Timeline</span>
          <ol className="blockview__timeline">
            {asList(data.entries).map((entry, index) => (
              <li key={entry.id ?? index} className="blockview__timeline-item">
                <div className="blockview__timeline-date">
                  {String(entry.source_date_label ?? '').trim()}
                  {entry.precision === 'approximate' ? <em> approximate</em> : null}
                  {entry.precision === 'range' ? <em> range</em> : null}
                </div>
                <div className="blockview__timeline-body">
                  {String(entry.era ?? '').trim() ? <span className="muted">Era: {entry.era}</span> : null}
                  <p className="blockview__figure-title"><RichText value={entry.title} /></p>
                  {textOf(entry.description).trim() ? <p><RichText value={entry.description} /></p> : null}
                  {entry.image_asset_id ? <span className="mono muted">{entry.image_asset_id}</span> : null}
                </div>
              </li>
            ))}
          </ol>
        </div>
      );
    case 'document': {
      const metadata = data.metadata ?? {};
      const pages = asList(data.pages);
      return (
        <div className="blockview__figure">
          <span className="blockview__figure-kind">{DOCUMENT_KINDS[data.kind] ?? 'Document'}</span>
          {textOf(metadata.title).trim() ? (
            <p className="blockview__figure-title"><RichText value={metadata.title} /></p>
          ) : null}
          <dl className="blockview__figure-details">
            {String(metadata.author ?? '').trim() ? (
              <>
                <dt>Author</dt>
                <dd>{metadata.author}</dd>
              </>
            ) : null}
            {String(metadata.date_label ?? '').trim() ? (
              <>
                <dt>Date</dt>
                <dd>{metadata.date_label}</dd>
              </>
            ) : null}
            {String(metadata.issuer ?? '').trim() ? (
              <>
                <dt>Issuer</dt>
                <dd>{metadata.issuer}</dd>
              </>
            ) : null}
          </dl>
          {pages.length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Pages</span>
              <div className="blockview__figure-legend">
                {pages.map((page, index) => (
                  <span key={page.asset_id ?? index}>
                    {String(page.printed_label ?? '').trim() || `Page ${page.pdf_index}`}
                  </span>
                ))}
              </div>
            </div>
          ) : null}
          {data.asset_id || pages.length ? (
            <div className="blockview__image-missing">
              <Icon name="box" size={20} />
              <span className="mono muted">{data.asset_id || pages[0]?.asset_id || '—'}</span>
            </div>
          ) : null}
          {asList(data.transcription).length ? (
            <div className="blockview__figure-note">
              <span className="blockview__figure-label">Full text</span>
              <BlockView blocks={asList(data.transcription)} />
            </div>
          ) : null}
        </div>
      );
    }
    case 'code':
      return (
        <div className="blockview__code">
          {textOf(data.label).trim() ? <span className="blockview__code-label">{textOf(data.label)}</span> : null}
          <pre dir="ltr">
            <code>{data.code}</code>
          </pre>
        </div>
      );
    case 'exercise_ref': {
      const task = data.ungraded_task && typeof data.ungraded_task === 'object' ? data.ungraded_task : {};
      const stimulus = Array.isArray(task.stimulus) ? task.stimulus : [];
      const referenced = Array.isArray(data.exercise_ids) ? data.exercise_ids.length : 0;
      const label = textOf(data.group_label).trim();
      return (
        <div className="blockview__exercise-ref">
          <div className="blockview__figure-note">
            <span className="blockview__figure-label">{label || 'Practice'}</span>
            {textOf(data.instructions).trim() ? <p>{textOf(data.instructions)}</p> : null}
          </div>
          {textOf(task.prompt).trim() ? <p>{textOf(task.prompt)}</p> : null}
          <BlockView blocks={stimulus} />
          {referenced > 0 ? (
            <p className="muted">
              {referenced === 1 ? '1 exercise opens' : `${referenced} exercises open`} in this lesson&apos;s
              practice set.
            </p>
          ) : null}
        </div>
      );
    }
    default:
      return <p className="muted">{textOf(data.text)}</p>;
  }
}
