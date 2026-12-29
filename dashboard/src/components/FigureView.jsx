import { createContext, useContext, useSyncExternalStore, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { api } from '../lib/api.js';
import { sanitizeFigureContent } from '../lib/figureSanitizer.js';
import { hasFigureToken, splitFigureTokens } from '../lib/figureTokens.js';
import ActivityFrame from './ActivityFrame.jsx';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';

const FigureContext = createContext(null);

// Figures are immutable content keyed by (subject, figure_key): the bytes only
// change when the figure is re-imported, which bumps its content_version. The
// dashboard caches resolved figures for a short while so a page full of tokens
// asks the server once, not once per token.
const RESOLVE_TTL = 5 * 60 * 1000;
const RETRY_AFTER = 15 * 1000;
const BATCH_DELAY = 40;
const MAX_KEYS = 50;

const records = new Map(); // `${subject}::${key}` -> { figure|null, at, error? }
const requested = new Set(); // cache keys queued or in flight
const pending = new Map(); // subject -> { keys:Set, timer }
const listeners = new Set();
let revision = 0;

const cacheKey = (subject, key) => `${subject}::${key}`;

function bump() {
  revision += 1;
  for (const listener of listeners) listener();
}

function subscribe(listener) {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

function getRevision() {
  return revision;
}

function isFresh(record) {
  return !record.error && Date.now() - record.at < RESOLVE_TTL;
}

async function flush(subject) {
  const entry = pending.get(subject);
  pending.delete(subject);
  if (!entry || !entry.keys.size) return;
  const keys = [...entry.keys];
  const batch = keys.slice(0, MAX_KEYS);
  for (const key of batch) requested.delete(cacheKey(subject, key));
  if (keys.length > MAX_KEYS) queue(subject, keys.slice(MAX_KEYS));

  try {
    const result = await api.get('/figures/resolve', { subject, keys: batch.join(',') });
    const seen = new Set();
    const now = Date.now();
    for (const figure of result?.figures ?? []) {
      records.set(cacheKey(subject, figure.figure_key), { figure, at: now });
      seen.add(figure.figure_key);
    }
    for (const key of result?.missing ?? []) {
      records.set(cacheKey(subject, key), { figure: null, at: now });
      seen.add(key);
    }
    for (const key of batch) {
      if (!seen.has(key)) records.set(cacheKey(subject, key), { figure: null, at: now });
    }
  } catch {
    const now = Date.now();
    for (const key of batch) records.set(cacheKey(subject, key), { figure: null, at: now, error: true });
  }
  bump();
}

function queue(subject, keys) {
  let entry = pending.get(subject);
  if (!entry) {
    entry = { keys: new Set(), timer: null };
    pending.set(subject, entry);
  }
  for (const key of keys) {
    entry.keys.add(key);
    requested.add(cacheKey(subject, key));
  }
  if (!entry.timer) entry.timer = setTimeout(() => flush(subject), BATCH_DELAY);
}

function request(subject, key) {
  if (!subject || !key) return;
  const id = cacheKey(subject, key);
  const record = records.get(id);
  if (record && !record.error && isFresh(record)) return;
  if (record?.error && Date.now() - record.at < RETRY_AFTER) return;
  if (requested.has(id)) return;
  queue(subject, [key]);
}

/** Drops cached figures for one subject, or all of them, after an import. */
export function invalidateFigures(subject = null) {
  if (subject) {
    for (const id of [...records.keys()]) if (id.startsWith(`${subject}::`)) records.delete(id);
  } else {
    records.clear();
  }
  bump();
}

/**
 * Scopes every figure below it to one subject. Figures are stored per subject
 * by name, so the same key can mean two different drawings in two subjects.
 * Without a provider a figure renders its neutral placeholder rather than
 * guessing a subject.
 */
export function FigureProvider({ subject, children }) {
  return <FigureContext.Provider value={subject || null}>{children}</FigureContext.Provider>;
}

function FigureStatus({ tone = 'neutral', icon = 'map', className = '', children }) {
  return (
    <div className={`figureview figureview--${tone} ${className}`.trim()} role="note">
      <Icon name={icon} size={18} />
      <span>{children}</span>
    </div>
  );
}

function StaticCanvas({ figure }) {
  const safe = sanitizeFigureContent({ content: figure.content, format: figure.format });
  if (!safe.ok) return null;
  return <div className="figureview__canvas" dir="ltr" dangerouslySetInnerHTML={{ __html: safe.html }} />;
}

function InteractiveCanvas({ figure }) {
  return (
    <div className={`figureview__interactive${figure.display === 'inline' ? ' figureview__interactive--inline' : ''}`}>
      <ActivityFrame html={figure.content} title={figure.title || figure.figure_key} />
    </div>
  );
}

function FigureCanvas({ figure }) {
  return figure.format === 'interactive' ? <InteractiveCanvas figure={figure} /> : <StaticCanvas figure={figure} />;
}

function FigureCaption({ figure, id }) {
  const title = String(figure.title ?? '').trim();
  const caption = String(figure.caption ?? '').trim();
  if (!title && !caption) return null;
  return (
    <figcaption className="figureview__caption" id={id}>
      {title ? <strong className="figureview__title">{title}</strong> : null}
      {caption ? <span className="figureview__caption-text">{caption}</span> : null}
    </figcaption>
  );
}

/**
 * Renders one stored figure: a sanitised SVG/HTML drawing inline, or a Level B
 * interactive document in the sandboxed frame. Missing, unfetched and broken
 * figures show a labelled repair state instead of silently vanishing, so an
 * author can see exactly which key needs importing.
 */
export function FigureView({ figureKey, display, className = '' }) {
  const { t } = useTranslation();
  const subject = useContext(FigureContext);
  const key = String(figureKey ?? '').trim();
  useSyncExternalStore(subscribe, getRevision);
  const [zoomed, setZoomed] = useState(false);

  // Requesting from render is safe: request() only queues a timer and never
  // calls a setter synchronously.
  request(subject, key);
  const record = key && subject ? records.get(cacheKey(subject, key)) : null;
  const figure = record?.figure ?? null;

  if (!key) {
    return (
      <FigureStatus tone="missing" className={className}>
        {t('figures.noKey')}
      </FigureStatus>
    );
  }
  if (!subject) {
    return (
      <FigureStatus tone="missing" className={className}>
        {t('figures.noSubject', { key })}
      </FigureStatus>
    );
  }
  if (!record) {
    return (
      <div className={`figureview figureview--loading ${className}`.trim()} role="status">
        <span className="spinner" aria-hidden="true" />
        <span>{t('figures.loading', { key })}</span>
      </div>
    );
  }
  if (record.error) {
    return (
      <FigureStatus tone="error" icon="alert" className={className}>
        {t('figures.loadError', { key })}
      </FigureStatus>
    );
  }
  if (!figure) {
    return (
      <FigureStatus tone="missing" className={className}>
        {t('figures.missing', { key })}
      </FigureStatus>
    );
  }

  const mode = display || figure.display || 'full';
  const isInteractive = figure.format === 'interactive';
  if (!isInteractive && !sanitizeFigureContent({ content: figure.content, format: figure.format }).ok) {
    return (
      <FigureStatus tone="error" icon="alert" className={className}>
        {t('figures.repair', { key })}
      </FigureStatus>
    );
  }

  const label = String(figure.alt_text ?? figure.title ?? key).trim();
  const captionId = `figure-caption-${key}`;
  const hasCaption = Boolean(String(figure.title ?? '').trim() || String(figure.caption ?? '').trim());

  return (
    <>
      <figure
        className={`figureview figureview--${mode} ${className}`.trim()}
        role={isInteractive ? undefined : 'img'}
        aria-label={isInteractive ? undefined : label}
        aria-labelledby={!isInteractive && hasCaption ? captionId : undefined}
      >
        {isInteractive ? (
          <InteractiveCanvas figure={figure} />
        ) : (
          <div className="figureview__frame">
            <StaticCanvas figure={figure} />
            {mode === 'zoomable' ? (
              <button
                type="button"
                className="figureview__zoom"
                aria-label={t('figures.zoom', { key })}
                onClick={() => setZoomed(true)}
              >
                <Icon name="search" size={15} />
              </button>
            ) : null}
          </div>
        )}
        <FigureCaption figure={figure} id={captionId} />
      </figure>
      {zoomed ? (
        <Modal
          portal
          wide
          title={figure.title || t('figures.zoom', { key })}
          description={figure.alt_text || undefined}
          onClose={() => setZoomed(false)}
        >
          <div className="figureview figureview--zoom">
            <FigureCanvas figure={{ ...figure, display: 'full' }} />
            <FigureCaption figure={figure} />
          </div>
        </Modal>
      ) : null}
    </>
  );
}

/**
 * Plain text that may reference figures by token, used where content is not a
 * canonical block (exam stimuli, answer text). Each run of words becomes a
 * paragraph and every token becomes a resolved figure between them.
 */
export function FigureText({ value, className = 'blockview__text' }) {
  const text = typeof value === 'string' ? value : String(value?.text ?? '');
  if (!hasFigureToken(text)) return <p className={className}>{text}</p>;

  const nodes = [];
  let buffer = '';
  const flush = () => {
    if (buffer.trim()) nodes.push(<p className={className} key={`text-${nodes.length}`}>{buffer}</p>);
    buffer = '';
  };
  for (const part of splitFigureTokens(text)) {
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
