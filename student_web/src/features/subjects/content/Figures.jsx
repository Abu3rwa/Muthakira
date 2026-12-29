import { useEffect, useRef, useState } from 'react';
import { useApp } from '../../../core/l10n.js';
import { Chevron, ContentText, Dialog, Icon } from '../../../ui/index.jsx';
import { useFile } from '../assets.js';
import { Rich } from './Rich.jsx';
import { hasWords, list, maps, numberOf, numberText, textOf, words } from './text.js';

const Kind = ({ icon, children }) => <p className="block-label t-label-medium"><Icon name={icon} size={18} /><span>{children}</span></p>;
const Label = ({ children }) => <h4 className="t-label-small strong figure-label">{children}</h4>;
const Muted = ({ value }) => <Rich value={value} className="t-body-small muted" />;

/** The width a drawing really has, so its words keep their size on any screen. */
function useWidth(fallback) {
  const box = useRef(null);
  const [width, setWidth] = useState(fallback);
  useEffect(() => {
    if (typeof ResizeObserver === 'undefined') return undefined;
    const watch = new ResizeObserver(([{ contentRect }]) => { if (contentRect.width > 0) setWidth(Math.round(contentRect.width)); });
    watch.observe(box.current);
    return () => watch.disconnect();
  }, []);
  return [box, width];
}

/** A picture of the book, or an honest frame that says it isn't here. */
export function Picture({ id, alt, label }) {
  const { t } = useApp();
  const { url, failed } = useFile(id);
  const [broken, setBroken] = useState(null);
  const [large, setLarge] = useState(false);
  if (failed || (url && broken === url)) return <div className="picture-missing"><p className="t-label-medium muted row"><Icon name="image_outlined" size={18} />{label ?? t('blockImageUnavailable')}</p><p className="t-body-small muted">{t('blockImageUnavailableHint')}</p></div>;
  if (!url) return <div className="skeleton picture-wait" role="status" aria-label={t('loading')} />;
  return (
    <>
      <button type="button" className="picture" aria-label={`${t('figureZoom')}: ${alt || label || t('figure')}`} onClick={() => setLarge(true)}><img src={url} alt={alt ?? ''} onError={() => setBroken(url)} /></button>
      {large && <Dialog title={alt || label || t('figure')} wide onClose={() => setLarge(false)} actions={<button type="button" className="btn text t-label-large" onClick={() => setLarge(false)}>{t('close')}</button>}><div className="picture-large" tabIndex={0}><img src={url} alt={alt ?? ''} /></div></Dialog>}
    </>
  );
}

const Spots = ({ spots }) => <ul className="spots">{maps(spots).map((spot, at) => <li key={spot.id ?? at}><Muted value={spot.label} />{hasWords(spot.description) && <Muted value={spot.description} />}</li>)}</ul>;

const PURPOSES = { photo: 'blockFigurePurposePhoto', illustration: 'blockFigurePurposeIllustration', facsimile: 'blockFigurePurposeFacsimile', figure: 'blockFigurePurposeFigure' };
export function PictureBlock({ data }) {
  const { t } = useApp();
  return (
    <figure className="block-panel figure-panel">
      {PURPOSES[data.purpose] && <p className="t-label-small ink-primary strong">{t(PURPOSES[data.purpose])}</p>}
      <Picture id={data.asset_id} alt={data.alt} />
      {words(data.alt).length > 0 && <Muted value={data.alt} />}
      {hasWords(data.caption) && <figcaption><Muted value={data.caption} /></figcaption>}
      {words(data.credit).length > 0 && <Muted value={data.credit} />}
      {hasWords(data.long_description) && <><Label>{t('blockFigureDescription')}</Label><Muted value={data.long_description} /></>}
      {maps(data.hotspots).length > 0 && <><Label>{t('blockFigureHotspots')}</Label><Spots spots={data.hotspots} /></>}
    </figure>
  );
}

export const GalleryBlock = ({ data }) => <div className={`gallery ${data.presentation === 'grid' ? 'in-grid' : ''}`}>{maps(data.items).map((item, at) => <PictureBlock key={item.id ?? at} data={item} />)}</div>;

const DIAGRAMS = { flow: 'blockDiagramKindFlow', cycle: 'blockDiagramKindCycle', hierarchy: 'blockDiagramKindHierarchy', network: 'blockDiagramKindNetwork', specialist_figure: 'blockDiagramKindSpecialist' };
export function DiagramBlock({ data }) {
  const { t } = useApp();
  if (data.representation === 'asset' && data.asset_id) return <PictureBlock data={{ ...data, purpose: 'figure', hotspots: [] }} />;
  const nodes = maps(data.nodes);
  const names = new Map(nodes.map((node) => [node.id, textOf(node.label).trim()]));
  const edge = ({ from, to, direction, connector, label }) => {
    const arrow = direction === 'both' ? '↔' : direction === 'none' || connector === 'line' ? '—' : '→';
    // An arrow doesn't turn with the text, so in Arabic it is written the other way round.
    const [first, last] = [names.get(from) ?? from, names.get(to) ?? to];
    const rtl = /[\u0600-\u06FF]/.test(first);
    return `${first} ${arrow === '→' && rtl ? '←' : arrow} ${last}${hasWords(label) ? ` (${textOf(label).trim()})` : ''}`;
  };
  return (
    <figure className="block-panel figure-panel" aria-label={data.alt || undefined}>
      <Kind icon="account_tree_outlined">{t(DIAGRAMS[data.kind] ?? 'blockDiagramTitle')}</Kind>
      {words(data.alt).length > 0 && <Muted value={data.alt} />}
      {nodes.length > 0 && <><Label>{t('blockDiagramNodes')}</Label><ul className="spots">{nodes.map((node, at) => <li key={node.id ?? at}><Muted value={node.label} /></li>)}</ul></>}
      {maps(data.edges).length > 0 && <><Label>{t('blockDiagramEdges')}</Label>{maps(data.edges).map((item, at) => <Muted key={item.id ?? at} value={edge(item)} />)}</>}
      {hasWords(data.long_description) && <><Label>{t('blockDiagramDescription')}</Label><Muted value={data.long_description} /></>}
    </figure>
  );
}

/* ------------------------------------------------------------------ charts */

const INKS = ['var(--primary)', 'var(--tertiary)', 'var(--secondary)', 'var(--error)', 'color-mix(in srgb, var(--primary) 55%, transparent)', 'color-mix(in srgb, var(--tertiary) 55%, transparent)'];
const ink = (at) => INKS[at % INKS.length];
const nameOf = (x) => (typeof x === 'number' ? numberText(x) : String(x ?? '').trim());

/** The picture and the table under it both read from this, so they always agree. */
export function readChart(data) {
  const series = maps(data.series).map((item) => ({ label: textOf(item.label).trim() || '—', points: maps(item.points).map((point) => ({ x: point.x, y: numberOf(point.y), label: words(point.label)[0] ?? nameOf(point.x) })) }));
  const [xAxis = {}, yAxis = {}] = maps(data.axes);
  const xs = series.flatMap((item) => item.points.map((point) => point.x)).filter((x) => x != null);
  const numeric = xs.length > 0 && xs.every((x) => typeof x === 'number');
  const names = numeric ? [...new Set(xs)].sort((a, b) => a - b).map(numberText) : [...new Set([...list(xAxis.categories).filter((name) => typeof name === 'string'), ...xs].map(nameOf).filter(Boolean))];
  const ys = series.flatMap((item) => item.points.map((point) => point.y)).filter((y) => y !== null);
  const log = yAxis.scale === 'log' && ys.length > 0 && Math.min(...ys) > 0;
  const measure = (value) => (log ? Math.log10(value) : value);
  const bound = (value, fallback) => (value !== null && (!log || value > 0) ? measure(value) : fallback);
  let from = bound(numberOf(yAxis.min), ys.length ? measure(Math.min(...ys)) : 0);
  let to = bound(numberOf(yAxis.max), ys.length ? measure(Math.max(...ys)) : 1);
  // A bar's length means nothing unless it starts from zero.
  if (data.kind === 'bar' && !log && numberOf(yAxis.min) === null) from = Math.min(0, from);
  if (from === to) { from -= 0.5; to += 0.5; }
  const at = (x) => names.indexOf(nameOf(x));
  const spread = names.map((name, index) => (names.length < 2 ? 0.5 : numeric ? (Number(name) - Number(names[0])) / (Number(names.at(-1)) - Number(names[0])) : index / (names.length - 1)));
  return {
    kind: data.kind, series, names, at, spread, ys, x: textOf(xAxis.label).trim(), unit: words(yAxis.unit)[0] ?? '',
    height: (y) => Math.min(1, Math.max(0, (measure(y) - from) / (to - from))), base: log ? 0 : Math.min(1, Math.max(0, (0 - from) / (to - from))),
    tick: (part) => { const value = from + (to - from) * part; return log ? 10 ** value : value; },
    slices: (series[0]?.points ?? []).filter((point) => point.y > 0),
  };
}
const tickText = (value) => (Math.abs(value) >= 100_000 || (value !== 0 && Math.abs(value) < 0.01) ? value.toExponential(1) : numberText(value));

function Plot({ chart, width }) {
  const height = 200;
  if (chart.kind === 'pie') {
    const total = chart.slices.reduce((sum, point) => sum + point.y, 0);
    const radius = Math.min(width, height) / 2 - 6;
    let turn = -Math.PI / 2;
    return (
      <g transform={`translate(${width / 2} ${height / 2})`}>
        {chart.slices.length === 1 ? <circle r={radius} fill={ink(0)} /> : chart.slices.map((point, at) => {
          const start = turn;
          turn += (2 * Math.PI * point.y) / total;
          const spot = (angle) => `${radius * Math.cos(angle)} ${radius * Math.sin(angle)}`;
          return <path key={at} d={`M0 0L${spot(start)}A${radius} ${radius} 0 ${turn - start > Math.PI ? 1 : 0} 1 ${spot(turn)}Z`} fill={ink(at)} />;
        })}
      </g>
    );
  }
  const plot = { left: 46, top: 14, right: Math.max(47, width - 8), bottom: height - 22 };
  const wide = plot.right - plot.left;
  const tall = plot.bottom - plot.top;
  const slot = wide / Math.max(1, chart.names.length);
  const bars = chart.kind === 'bar';
  const x = (at) => (bars ? plot.left + slot * (at + 0.5) : plot.left + wide * chart.spread[at]);
  const y = (value) => plot.bottom - tall * chart.height(value);
  const every = Math.max(1, Math.ceil(chart.names.length / Math.max(1, Math.floor(wide / 48))));
  const thick = Math.max(2, (slot * 0.7) / Math.max(1, chart.series.length));
  const zero = plot.bottom - tall * chart.base;
  const longest = Math.max(4, Math.floor(Math.min(90, wide / Math.min(4, chart.names.length)) / 6));
  return (
    <>
      {[0, 0.25, 0.5, 0.75, 1].map((part) => <g key={part}><line x1={plot.left} x2={plot.right} y1={plot.bottom - tall * part} y2={plot.bottom - tall * part} stroke="var(--outline-variant)" /><text x={plot.left - 4} y={plot.bottom - tall * part + 3.5} textAnchor="end">{tickText(chart.tick(part))}</text></g>)}
      {chart.names.map((name, at) => at % every === 0 && <text key={name} x={x(at)} y={plot.bottom + 15} textAnchor={!bars && at === 0 ? 'start' : !bars && at === chart.names.length - 1 && at > 0 ? 'end' : 'middle'}>{name.length > longest ? `${name.slice(0, longest - 1)}…` : name}</text>)}
      {chart.series.map((series, order) => {
        const points = series.points.map((point) => ({ ...point, at: chart.at(point.x) }));
        if (bars) return points.map((point) => point.y !== null && point.at >= 0 && <rect key={`${order}-${point.at}`} x={x(point.at) - (chart.series.length * thick) / 2 + thick * order} y={Math.min(y(point.y), zero)} width={thick} height={Math.abs(y(point.y) - zero)} fill={ink(order)} />);
        const spots = points.filter((point) => point.y === null || point.at >= 0);
        if (chart.kind === 'scatter') return spots.map((point, at) => point.y !== null && <circle key={`${order}-${at}`} cx={x(point.at)} cy={y(point.y)} r="3.5" fill={ink(order)} />);
        // A missing value leaves a gap instead of a line that was never measured.
        const runs = spots.reduce((all, point) => { if (point.y === null) all.push([]); else all.at(-1).push(`${x(point.at)} ${y(point.y)}`); return all; }, [[]]).filter((run) => run.length);
        return runs.map((run, at) => (
          <g key={`${order}-${at}`}>
            {chart.kind === 'area' && run.length > 1 && <path d={`M${run[0].split(' ')[0]} ${plot.bottom}L${run.join('L')}L${run.at(-1).split(' ')[0]} ${plot.bottom}Z`} fill={ink(order)} opacity="0.18" />}
            {run.length > 1 ? <path d={`M${run.join('L')}`} fill="none" stroke={ink(order)} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" /> : <circle cx={run[0].split(' ')[0]} cy={run[0].split(' ')[1]} r="3" fill={ink(order)} />}
          </g>
        ));
      })}
    </>
  );
}

const CHARTS = { bar: 'blockChartKindBar', line: 'blockChartKindLine', scatter: 'blockChartKindScatter', area: 'blockChartKindArea', pie: 'blockChartKindPie' };
export function ChartBlock({ data }) {
  const { t } = useApp();
  const [box, width] = useWidth(320);
  const chart = readChart(data);
  const drawn = chart.kind === 'pie' ? chart.slices.length > 0 : chart.ys.length > 0;
  const legend = chart.kind === 'pie' ? chart.slices.map((point) => point.label) : chart.series.map((series) => series.label);
  return (
    <figure className="block-panel figure-panel">
      <Kind icon="insert_chart_outlined_rounded">{t(CHARTS[data.kind] ?? 'blockChartTitle')}</Kind>
      {hasWords(data.title) && <Rich value={data.title} className="t-title-small" />}
      <div ref={box}>{drawn && <svg className="plot" dir="ltr" width={width} height="200" viewBox={`0 0 ${width} 200`} role="img" aria-label={textOf(data.data_description) || textOf(data.title) || t('blockChartTitle')}><Plot chart={chart} width={width} /></svg>}</div>
      {drawn && (data.legend || chart.kind === 'pie') && <ul className="legend t-body-small muted">{legend.map((name, at) => <li key={at}><span style={{ background: ink(at) }} /><ContentText>{name}</ContentText></li>)}</ul>}
      <Label>{t('blockChartData')}</Label>
      {chart.names.length === 0 ? <p className="t-body-small muted">{t('blockChartEmpty')}</p> : (
        <div className="grid-scroll" tabIndex={0} role="group" aria-label={t('blockChartData')}>
          <table className="chart-table t-body-small">
            <thead><tr><th scope="col" className="t-label-small">{chart.x || t('blockChartCategory')}</th>{chart.series.map((series, at) => <th key={at} scope="col" className="t-label-small">{series.label}{chart.unit && ` (${chart.unit})`}</th>)}</tr></thead>
            <tbody>{chart.names.map((name) => <tr key={name}><th scope="row" dir="auto">{name}</th>{chart.series.map((series, at) => <td key={at} dir="ltr">{numberText(series.points.find((point) => nameOf(point.x) === name)?.y ?? null)}</td>)}</tr>)}</tbody>
          </table>
        </div>
      )}
      {hasWords(data.data_description) && <><Label>{t('blockChartDescription')}</Label><Muted value={data.data_description} /></>}
    </figure>
  );
}

export function MapBlock({ data }) {
  const { t } = useApp();
  const size = numberOf(data.scale?.value);
  const scale = size === null ? textOf(data.scale?.label).trim() : words(numberText(size), data.scale.unit).join(' ');
  return (
    <figure className="block-panel figure-panel">
      <Kind icon="public_rounded">{t('blockMapTitle')}</Kind>
      {hasWords(data.title) && <Rich value={data.title} className="t-title-small" />}
      <Picture id={data.asset_id} alt={data.alt} />
      {words(data.alt).length > 0 && <Muted value={data.alt} />}
      {maps(data.legend).length > 0 && <><Label>{t('blockMapLegend')}</Label><ul className="spots">{maps(data.legend).map((item, at) => <li key={item.id ?? at}><Muted value={item.label} /></li>)}</ul></>}
      {scale && <><Label>{t('blockMapScale')}</Label><Muted value={scale} /></>}
      {hasWords(data.orientation_note) && <><Label>{t('blockMapOrientation')}</Label><Muted value={data.orientation_note} /></>}
      {maps(data.hotspots).length > 0 && <><Label>{t('blockMapHotspots')}</Label><Spots spots={data.hotspots} /></>}
      {hasWords(data.long_description) && <><Label>{t('blockMapDescription')}</Label><Muted value={data.long_description} /></>}
    </figure>
  );
}

export function TimelineBlock({ data }) {
  const { t } = useApp();
  const across = data.presentation === 'horizontal';
  const entries = maps(data.entries);
  return (
    <section>
      <Kind icon="timeline_rounded">{t('blockTimelineTitle')}</Kind>
      <ol className={across ? 'time-across' : 'time-down'} tabIndex={across ? 0 : undefined}>
        {entries.map((event, at) => (
          <li key={event.id ?? at}>
            {across && at > 0 && <span className="muted"><Chevron size={18} /></span>}
            <div className="block-panel">
              <p className="row wrap t-label-small muted">
                {event.source_date_label && <ContentText className="step-chip">{event.source_date_label}</ContentText>}
                {event.era && <span>{t('blockTimelineEra')}: {event.era}</span>}
                {{ approximate: 1, range: 1 }[event.precision] && <em>{t(event.precision === 'range' ? 'blockTimelineRange' : 'blockTimelineApproximate')}</em>}
              </p>
              <Rich value={event.title} className="t-title-small" />
              {hasWords(event.description) && <Muted value={event.description} />}
              {event.image_asset_id && <Picture id={event.image_asset_id} alt={textOf(event.title)} />}
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}

const DOCUMENTS = { letter: 'blockDocumentKindLetter', form: 'blockDocumentKindForm', primary_source: 'blockDocumentKindPrimarySource', pdf_excerpt: 'blockDocumentKindPdfExcerpt', technical_document: 'blockDocumentKindTechnical', other: 'blockDocumentKindOther' };
export function DocumentBlock({ data, compact, Blocks }) {
  const { t } = useApp();
  const about = data.metadata ?? {};
  const facts = [['blockDocumentAuthor', about.author], ['blockDocumentDate', about.date_label], ['blockDocumentIssuer', about.issuer]].filter(([, value]) => words(value).length);
  const pages = maps(data.pages);
  const image = data.asset_id || pages[0]?.asset_id;
  return (
    <section className="block-panel figure-panel">
      <Kind icon="description_outlined">{t(DOCUMENTS[data.kind] ?? 'blockDocumentTitle')}</Kind>
      {hasWords(about.title) && <Rich value={about.title} className="t-title-small" />}
      {facts.length > 0 && <><Label>{t('blockDocumentDetails')}</Label>{facts.map(([label, value]) => <p key={label} className="t-body-small muted"><strong>{t(label)}:</strong> <ContentText>{value}</ContentText></p>)}</>}
      {pages.length > 0 && <><Label>{t('blockDocumentPages')}</Label><p className="block-pills">{pages.map((page, at) => <span key={at} className="t-body-small muted" dir="auto">{words(page.printed_label)[0] ?? t('blockDocumentPage', { page: page.pdf_index })}</span>)}</p></>}
      {image && <Picture id={image} label={t('blockDocumentFacsimile')} />}
      {maps(data.transcription).length > 0 && <><Label>{t('blockDocumentTranscription')}</Label><Blocks blocks={data.transcription} compact={compact} /></>}
    </section>
  );
}
