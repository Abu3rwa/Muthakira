import { createContext, memo, useContext, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { contentDirection } from '../../../core/bidi.js';
import { useApp } from '../../../core/l10n.js';
import { ContentText, Icon } from '../../../ui/index.jsx';
import { FigureByKey } from '../../content/RichText.jsx';
import { ChartBlock, DiagramBlock, DocumentBlock, GalleryBlock, MapBlock, PictureBlock, TimelineBlock } from './Figures.jsx';
import { AudioBlock, VideoBlock } from './Media.jsx';
import { Formula, Rich, Run, readingClass, runsOf } from './Rich.jsx';
import { blockText, blocksOf, hasWords, list, listMarker, listStyle, maps, quoteSource, scriptureSource, textOf, words } from './text.js';

/** The blocks around this one: a procedure shows the safety note it points to. */
const Around = createContext([]);

/** Lesson content, one block under another. */
export const Blocks = memo(function Blocks({ blocks, compact = false }) {
  const all = useMemo(() => blocksOf(blocks), [blocks]);
  const inside = new Set(all.filter((block) => block.type === 'procedure').flatMap((block) => list(block.data?.safety_block_ids)));
  return (
    <Around.Provider value={all}>
      <div className={`blocks ${compact ? 'compact' : ''}`}>
        {all.filter((block) => !(block.type === 'callout' && inside.has(block.id))).map((block, at) => {
          const Block = KINDS[block.type] ?? Unsupported;
          return <Block key={block.id || at} data={block.data ?? {}} type={block.type} compact={compact} body={readingClass(blockText(block), compact)} />;
        })}
      </div>
    </Around.Provider>
  );
});

const Labelled = ({ icon, tone = '', children, size = 18 }) => <p className={`block-label t-label-medium ${tone}`}><Icon name={icon} size={size} /><span>{children}</span></p>;

const Heading = ({ data }) => <Rich as={(data.level ?? 3) >= 4 ? 'h4' : 'h3'} value={data.text} className={(data.level ?? 3) >= 4 ? 't-title-medium' : 't-title-large'} />;

function Quote({ data, body }) {
  const source = quoteSource(data.attribution);
  return (
    <blockquote className="block-aside">
      <Rich value={data.text} className={`${body} r-em ${data.presentation === 'pull_quote' ? 'pull' : ''}`} />
      {source && <ContentText as="p" className="t-label-small muted quote-source">{`— ${source}`}</ContentText>}
    </blockquote>
  );
}

const MathBlock = ({ data, body }) => <div className={`formula-line ${body}`}><Formula block tex={data.tex} plain={data.plain_text} /></div>;

function List({ data, body }) {
  const style = listStyle(data);
  const items = (nodes, start) => (
    <ul className="block-list" role="list">
      {list(nodes).map((node, at) => (
        <li key={node?.id ?? at}>
          <span className="t-body-large muted marker" aria-hidden={style === 'bullet' || undefined}>{style === 'checklist' ? <Icon name="check_box_outline_blank_rounded" size={18} /> : listMarker(style, start + at)}</span>
          <div className="grow"><Rich value={node?.text ?? node} className={body} />{list(node?.children).length > 0 && items(node.children, 1)}</div>
        </li>
      ))}
    </ul>
  );
  return items(data.items, Number.isInteger(data.start) ? data.start : 1);
}

const TONES = {
  tip: ['lightbulb_outline_rounded', 'calloutTip', 'tertiary'], remember: ['push_pin_outlined', 'calloutRemember', 'primary'], definition: ['menu_book_outlined', 'calloutDefinition', 'primary'],
  rule: ['rule_rounded', 'calloutRule', 'primary'], warning: ['warning_amber_rounded', 'calloutWarning', 'error'], safety: ['health_and_safety_outlined', 'calloutSafety', 'error'],
  misconception: ['report_problem_outlined', 'calloutMisconception', 'error'], note: ['info_outline_rounded', 'calloutNote', 'primary'],
};
function Callout({ data, compact }) {
  const { t } = useApp();
  const [icon, label, tone] = TONES[data.tone] ?? TONES.note;
  return (
    <aside className={`block-aside tone-${tone}`}>
      <Labelled icon={icon} tone="toned">{t(label)}</Labelled>
      {hasWords(data.title) && <Rich value={data.title} className="t-title-small" />}
      {blocksOf(data.blocks).length > 0 && <div className="gap-top"><Blocks blocks={data.blocks} compact={compact} /></div>}
    </aside>
  );
}

function Glossary({ data }) {
  const { t } = useApp();
  return (
    <dl className="glossary">
      {maps(data.entries).map((entry, at) => {
        const facts = words(entry.part_of_speech, entry.pronunciation, entry.ipa, entry.root && `${t('blockGlossaryRoot')}: ${entry.root}`, entry.pattern && `${t('blockGlossaryPattern')}: ${entry.pattern}`);
        return (
          <div key={entry.id ?? at}>
            <Rich as="dt" value={entry.term} className="t-title-small ink-primary" />
            {facts.length > 0 && <dd className="t-label-small muted">{facts.join(' · ')}</dd>}
            <Rich as="dd" value={entry.meaning} className="t-body-medium loose" />
            {maps(entry.forms).length > 0 && <dd className="block-pills">{maps(entry.forms).map((form, index) => <Rich key={index} as="span" value={form.value} className="t-label-small" />)}</dd>}
            {hasWords(entry.example) && <Rich as="dd" value={entry.example} className="t-body-small muted roomy r-em" />}
          </div>
        );
      })}
    </dl>
  );
}

function Dialogue({ data }) {
  const names = new Map(maps(data.speakers).map((speaker) => [speaker.id, textOf(speaker.label)]));
  return (
    <div className="stack gap-xs dialogue">
      {maps(data.turns).map((turn, at) => <div key={turn.id ?? at}><p className="t-label-medium ink-primary strong" dir="auto">{names.get(turn.speaker_id) ?? ''}</p><Rich value={turn.text} className="t-body-medium loose" /></div>)}
    </div>
  );
}

const Numbered = ({ mark, children }) => <li><span className="t-label-small ink-primary strong mark-cell">{mark}</span><div className="grow">{children}</div></li>;

function Footnotes({ data }) {
  const { t } = useApp();
  return (
    <div className="block-notes">
      <p className="t-label-medium muted">{t('blockFootnotesTitle')}</p>
      <ul>{maps(data.notes).map((note, at) => <Numbered key={note.id ?? at} mark={note.label}><Rich value={note.text} className="t-body-small muted roomy" /></Numbered>)}</ul>
    </div>
  );
}

function SourceLink({ data }) {
  const { t, fmt } = useApp();
  const target = data.target ?? {};
  const where = target.kind === 'external' ? words(target.domain)[0] ?? t('blockSourceLinkExternal')
    : target.kind === 'source_page' ? words(target.printed_label)[0] ?? (Number.isFinite(target.pdf_index) ? t('subjectLessonPage', { page: fmt.integer(target.pdf_index) }) : t('blockSourceLinkPage'))
      : t('blockSourceLinkInternal');
  return (
    <div className="row source-link">
      <span className="muted"><Icon name={target.kind === 'external' ? 'open_in_new_rounded' : 'link_rounded'} size={18} /></span>
      <div className="grow"><Rich value={data.label} className="t-body-medium ink-primary" />{hasWords(data.description) && <Rich value={data.description} className="t-body-small muted" />}<p className="t-label-small muted" dir="auto">{where}</p></div>
    </div>
  );
}

const Layout = ({ data, compact }) => (
  <div className="block-layout"><div>
    <Blocks blocks={data.primary} compact={compact} />
    {hasWords(data.relationship_label) && <Rich value={data.relationship_label} className="t-label-medium muted center relation" />}
    {blocksOf(data.secondary).length > 0 && <div className="second"><Blocks blocks={data.secondary} compact={compact} /></div>}
  </div></div>
);

const SMALLEST_PAIR = 15;
/**
 * The two halves of a verse share one line when they fit at a readable size,
 * and the whole poem uses one size, as the book prints it.
 */
function Poetry({ data, body }) {
  const { t } = useApp();
  const box = useRef(null);
  const [fit, setFit] = useState({ paired: true, scale: 1 });
  useLayoutEffect(() => {
    const poem = box.current;
    const measure = () => {
      const ruler = poem.querySelector('.ruler');
      const column = (ruler.clientWidth - (ruler.clientWidth >= 480 ? 16 : 12)) / 2;
      const widest = Math.max(0, ...[...ruler.children].map((half) => half.offsetWidth));
      const size = parseFloat(getComputedStyle(ruler).fontSize) || 22;
      const scale = widest > column && column > 0 ? (column * 0.96) / widest : 1;
      const paired = size * scale >= SMALLEST_PAIR;
      setFit((old) => (old.paired === paired && Math.abs(old.scale - scale) < 0.01 ? old : { paired, scale: paired ? scale : 1 }));
    };
    measure();
    void document.fonts?.ready.then(() => poem.isConnected && measure());
    if (typeof ResizeObserver === 'undefined') return undefined;
    const watch = new ResizeObserver(measure);
    watch.observe(poem);
    return () => watch.disconnect();
  }, [data]);
  const facts = words(data.author, data.meter && `${t('blockPoetryMeter')}: ${data.meter}`, data.rhyme && `${t('blockPoetryRhyme')}: ${data.rhyme}`);
  const stanzas = maps(data.stanzas).map((stanza) => maps(stanza.lines));
  return (
    <div className="block-aside poetry" ref={box}>
      {hasWords(data.title) && <Rich value={data.title} className="t-title-small center" />}
      {facts.length > 0 && <p className="t-label-small muted center">{facts.join(' · ')}</p>}
      <div className={`ruler ${body}`} aria-hidden="true">{stanzas.flat().filter((line) => hasWords(line.second)).flatMap((line, at) => [<span key={`${at}a`}>{textOf(line.first)}</span>, <span key={`${at}b`}>{textOf(line.second)}</span>])}</div>
      {stanzas.map((lines, stanza) => (
        <div key={stanza} className="stanza">
          {lines.map((line, at) => {
            const pair = hasWords(line.second);
            return (
              <div key={line.id ?? at} className={`verse ${pair ? (fit.paired ? 'pair' : 'stacked') : ''}`}>
                <div className={`grow ${body}`} style={pair && fit.scale !== 1 ? { '--fit': fit.scale } : undefined}><Rich value={line.first} />{pair && <Rich value={line.second} />}</div>
                {words(line.source_number).length > 0 && <span className="t-label-small muted">{line.source_number}</span>}
              </div>
            );
          })}
        </div>
      ))}
    </div>
  );
}

const SCRIPTURES = { quran: 'blockScriptureQuran', hadith: 'blockScriptureHadith', biblical_passage: 'blockScriptureBiblical', prayer: 'blockScripturePrayer' };
function Scripture({ data, body }) {
  const { t } = useApp();
  const source = scriptureSource(data.attribution);
  const language = { ar: 'languageArabic', en: 'languageEnglish' }[data.translation?.language];
  return (
    <div className="block-panel">
      <Labelled icon="menu_book_rounded">{t(SCRIPTURES[data.kind] ?? 'blockScriptureOther')}</Labelled>
      {source && <p className="t-label-small muted" dir="auto">{source}</p>}
      <Rich value={data.text} className={`${body} gap-top`} />
      {hasWords(data.translation?.text) && <div className="block-notes gap-top"><p className="t-label-small muted">{[t('blockScriptureTranslation'), language && t(language)].filter(Boolean).join(' · ')}</p><Rich value={data.translation.text} className="t-body-medium loose" /></div>}
    </div>
  );
}

/** Marks the words each note is about, and keeps the text's own marks inside them. */
function noted(value, notes) {
  const out = [];
  const plain = textOf(value);
  const own = runsOf(value);
  const runs = own.map((run) => run.text).join('') === plain ? own : [{ text: plain }];
  const add = (from, to, number) => {
    let start = 0;
    const pieces = [];
    for (const [at, run] of runs.entries()) {
      const words = run.text.slice(Math.max(0, from - start), Math.max(0, to - start));
      if (words) pieces.push(<Run key={at} run={run}>{words}</Run>);
      start += run.text.length;
    }
    out.push(number ? <span key={from}><mark className="noted">{pieces}</mark><sup className="note-ref">{number}</sup></span> : <span key={from}>{pieces}</span>);
  };
  let done = 0;
  notes.map((note, at) => ({ from: note.start ?? 0, to: Math.min(note.end ?? 0, plain.length), number: at + 1 })).sort((a, b) => a.from - b.from).forEach(({ from, to, number }) => {
    if (from < done || to <= from) return;
    if (from > done) add(done, from);
    add(from, to, number);
    done = to;
  });
  if (done < plain.length) add(done, plain.length);
  return out;
}
function AnnotatedText({ data, body }) {
  const { t } = useApp();
  const notes = maps(data.annotations);
  const plain = textOf(data.text);
  return (
    <div>
      {data.presentation !== 'linked_notes' && notes.length > 0 ? <div dir={contentDirection(plain)} className={`content ${body}`}>{noted(data.text, notes)}</div> : <Rich value={data.text} className={body} />}
      {notes.length > 0 && (
        <div className="block-notes gap-top"><p className="t-label-medium muted">{t('blockAnnotationsTitle')}</p>
          <ul>{notes.map((note, at) => <Numbered key={note.id ?? at} mark={at + 1}><Rich value={note.label} className="t-label-medium strong" /><Rich value={note.explanation} className="t-body-small muted loose" /></Numbered>)}</ul></div>
      )}
    </div>
  );
}

/** A cell is a word, a rich text, or a rich text with its place in the table. */
const cell = (value, head) => (value && typeof value === 'object' && 'text' in value
  ? { value: 'runs' in value ? value : value.text, head: head || Boolean(value.header), across: value.colspan, down: value.rowspan } : { value, head });
function Table({ data, compact }) {
  const columns = maps(data.columns);
  const heads = list(data.header_rows).length ? list(data.header_rows) : list(data.headers).length ? [data.headers] : columns.length ? [columns.map((column) => column.label)] : [];
  const rows = list(data.rows).map((row) => list(Array.isArray(row) ? row : row?.cells).map((item) => cell(item, false)));
  const width = Math.max(1, columns.length, ...[...heads.map((row) => list(row).map((item) => cell(item, true))), ...rows].map((row) => row.reduce((sum, item) => sum + (item.across ?? 1), 0)));
  const line = (row, head) => row.map((item, at) => {
    const Tag = item.head ? 'th' : 'td';
    const align = row.length === columns.length ? columns[at]?.align : undefined;
    return <Tag key={at} colSpan={item.across > 1 ? Math.min(item.across, 12) : undefined} rowSpan={item.down > 1 ? Math.min(item.down, 200) : undefined} scope={head ? 'col' : item.head ? 'row' : undefined} style={['center', 'end'].includes(align) ? { textAlign: align } : undefined}><Rich value={item.value} className={item.head ? 't-label-medium strong' : 't-body-medium'} style={{ textAlign: 'inherit' }} /></Tag>;
  });
  return (
    <figure className="block-table">
      <div className="grid-scroll" tabIndex={0} role="group" aria-label={textOf(data.caption) || undefined}>
        <table style={{ minWidth: width * (compact ? 84 : 108) }}>
          {heads.length > 0 && <thead>{heads.map((row, at) => <tr key={at}>{line(list(row).map((item) => cell(item, true)), true)}</tr>)}</thead>}
          <tbody>{rows.map((row, at) => <tr key={at}>{line(row, false)}</tr>)}</tbody>
        </table>
      </div>
      {[data.caption, ...list(data.notes)].filter(hasWords).map((note, at) => <Rich key={at} as={at ? 'p' : 'figcaption'} value={note} className="t-label-small muted" />)}
    </figure>
  );
}

function EquationSteps({ data, body }) {
  const { t } = useApp();
  return (
    <ol className="block-panel equation" aria-label={t('blockEquationStepsTitle')}>
      {maps(data.steps).map((step, at) => (
        <li key={step.id ?? at}><span className="t-label-medium ink-primary strong mark-cell">{at + 1}</span>
          <div className="grow">{words(step.reference_label).length > 0 && <p className="t-label-small muted">{step.reference_label}</p>}<div className={`formula-line ${body}`}><Formula tex={step.tex} plain={step.plain_text} /></div>{hasWords(step.explanation) && <Rich value={step.explanation} className={`${body} muted smaller`} />}</div></li>
      ))}
    </ol>
  );
}

function Tokens({ tokens }) {
  return maps(tokens).map((token, at) => {
    const size = token.charge?.magnitude ?? 0;
    const sign = token.charge?.sign === 'negative' ? '−' : '+';
    return <span key={at}>{token.kind === 'group' ? <>(<Tokens tokens={token.tokens} />)</> : <>{token.isotope != null && <sup>{token.isotope}</sup>}{token.symbol}</>}{token.count != null && <sub>{token.count}</sub>}{size > 0 && <sup>{size === 1 ? sign : `${size}${sign}`}</sup>}</span>;
  });
}
const Compounds = ({ items }) => maps(items).map((item, at) => <span key={at}>{at > 0 && ' + '}{item.coefficient}<Tokens tokens={item.tokens} />{item.state && <sub>({item.state})</sub>}</span>);
function Chemistry({ data, body }) {
  const reaction = list(data.reactants).length > 0 || list(data.products).length > 0;
  return (
    <div className="block-panel"><div className={`formula-line chemistry ${body}`} dir="ltr" role="img" aria-label={words(data.plain_text)[0]}>
      {reaction ? (
        <><span><Compounds items={data.reactants} /></span>
          <span className="reaction">{hasWords(data.conditions_above) && <Rich as="small" value={data.conditions_above} />}<span className="arrow">{data.arrow === 'forward' ? '→' : '⇌'}</span>{hasWords(data.conditions_below) && <Rich as="small" value={data.conditions_below} />}</span>
          <span><Compounds items={data.products} /></span></>
      ) : maps(data.tokens).length ? <span><Tokens tokens={data.tokens} /></span> : data.plain_text}
    </div></div>
  );
}

const Composite = ({ icon, label, title, children }) => (
  <section className="block-panel composite"><header><Labelled icon={icon}>{label}</Labelled>{hasWords(title) && <Rich value={title} className="t-title-small" />}</header><div>{children}</div></section>
);
const Section = ({ label, blocks, compact, children }) => ((children ?? blocksOf(blocks).length > 0) ? <><h4 className="t-label-medium strong section-label">{label}</h4>{children ?? <Blocks blocks={blocks} compact={compact} />}</> : null);
function Steps({ steps, compact }) {
  const { t } = useApp();
  return (
    <ol className="block-steps">
      {steps.map((step, at) => <li key={step.id ?? at}><span className="t-label-small step-chip" aria-label={t('blockStepNumber', { number: at + 1 })}>{words(step.source_number)[0] ?? at + 1}</span><div className="grow">{hasWords(step.title ?? step.label) && <Rich value={step.title ?? step.label} className="t-title-small" />}<Blocks blocks={step.blocks} compact={compact} /></div></li>)}
    </ol>
  );
}

function WorkedExample({ data, compact }) {
  const { t } = useApp();
  const steps = maps(data.steps);
  return (
    <Composite icon="edit_note_rounded" label={t({ proof: 'blockWorkedProof', case: 'blockWorkedCase' }[data.variant] ?? 'blockWorkedSolution')} title={data.title}>
      <Section label={t('blockWorkedProblem')} blocks={data.problem} compact={compact} />
      <Section label={t('blockWorkedGivens')} blocks={data.givens} compact={compact} />
      {steps.length > 0 && <Section label={t('blockWorkedSteps')}><Steps steps={steps} compact={compact} /></Section>}
      <Section label={t('blockWorkedConclusion')} blocks={data.conclusion} compact={compact} />
      <Section label={t('blockWorkedCheck')} blocks={data.check} compact={compact} />
    </Composite>
  );
}

function Procedure({ data, compact }) {
  const { t } = useApp();
  const around = useContext(Around);
  const wanted = list(data.safety_block_ids);
  const materials = list(data.materials).filter(hasWords);
  const steps = maps(data.steps);
  return (
    <Composite icon="science_outlined" label={t('blockProcedureSteps')} title={data.title}>
      {materials.length > 0 && <Section label={t('blockProcedureMaterials')}><ul className="bullets t-body-medium">{materials.map((item, at) => <Rich as="li" key={at} value={item} />)}</ul></Section>}
      <Section label={t('blockProcedureSafety')} blocks={around.filter((block) => wanted.includes(block.id) && block.type !== 'procedure')} compact={compact} />
      {steps.length > 0 && <Section label={t('blockProcedureSteps')}><Steps steps={steps} compact={compact} /></Section>}
      <Section label={t('blockProcedureObservations')} blocks={data.observations} compact={compact} />
      <Section label={t('blockProcedureConclusion')} blocks={data.conclusion} compact={compact} />
    </Composite>
  );
}

function Code({ data }) {
  const about = words(textOf(data.label), data.language).join(' · ');
  return <div className="block-code" dir="ltr">{about && <p className="t-label-small muted">{about}</p>}<pre tabIndex={0}><code className="t-body-medium">{data.code}</code></pre></div>;
}

function ExerciseNote({ data, compact }) {
  const { t } = useApp();
  const task = data.ungraded_task ?? {};
  return (
    <div className="block-panel low">
      <Labelled icon="edit_note_rounded">{textOf(data.group_label).trim() || t('practice')}</Labelled>
      {hasWords(data.instructions) && <Rich value={data.instructions} className="t-body-small gap-top" />}
      {hasWords(task.prompt) && <Rich value={task.prompt} className="t-body-medium gap-top" />}
      {blocksOf(task.stimulus).length > 0 && <div className="gap-top"><Blocks blocks={task.stimulus} compact={compact} /></div>}
      {list(data.exercise_ids).length > 0 && <p className="t-label-small muted gap-top">{t('readerExerciseRefNote')}</p>}
    </div>
  );
}

function Unsupported({ type }) {
  const { t } = useApp();
  return <div className="block-panel unknown"><span className="error-text"><Icon name="help_outline_rounded" /></span><div className="grow"><p className="t-title-small">{t('blockUnsupportedTitle')}</p><p className="t-body-small muted">{t('blockUnsupportedBody', { type })}</p></div></div>;
}

const Words = ({ data, body }) => <Rich value={data.text} className={body} />;
const Drawing = ({ data }) => <FigureByKey name={data.figure_key} display={data.display ?? 'full'} />;

const KINDS = {
  text: Words, heading: Heading, quote: Quote, math: MathBlock, list: List, callout: Callout, glossary: Glossary, dialogue: Dialogue, footnotes: Footnotes, source_link: SourceLink,
  layout: Layout, poetry: Poetry, scripture: Scripture, annotated_text: AnnotatedText, table: Table, equation_steps: EquationSteps, chemistry: Chemistry, worked_example: WorkedExample,
  procedure: Procedure, code: Code, exercise_ref: ExerciseNote, figure: Drawing, image: PictureBlock, gallery: GalleryBlock, diagram: DiagramBlock, chart: ChartBlock, map: MapBlock,
  timeline: TimelineBlock, document: (props) => <DocumentBlock {...props} Blocks={Blocks} />, audio: AudioBlock, video: VideoBlock,
};
