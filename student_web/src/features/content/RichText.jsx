import { createContext, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { contentDirection } from '../../core/bidi.js';
import { useApp } from '../../core/l10n.js';
import { Button, Dialog, Icon } from '../../ui/index.jsx';
import { FRAME_PERMISSIONS, prepareDocument } from '../activities/bridge.js';

/** Drawings travel beside a paper; its texts point at them as [[fig:key]]. */
const TOKEN = /\[\[\s*fig\s*:\s*([^\]]*?)\s*\]\]/gi;
const Figures = createContext(new Map());

export function FiguresProvider({ figures, children }) {
  const map = useMemo(() => new Map((figures ?? []).map((figure) => [figure.figure_key, figure])), [figures]);
  return <Figures.Provider value={map}>{children}</Figures.Provider>;
}

export const withoutFigures = (text) => String(text ?? '').replace(TOKEN, ' ').replace(/\s+/g, ' ').trim();

/** The words and drawings of a text, to place inside another line. */
export const richParts = (text) => String(text ?? '').split(TOKEN)
  .map((part, index) => (index % 2 ? <FigureByKey key={index} name={part} /> : part.trim() && <span key={index}>{part}</span>));

export function RichText({ children, className = '', style }) {
  const text = String(children ?? '');
  const parts = text.split(TOKEN);
  const plain = withoutFigures(text);
  const dir = contentDirection(plain);
  // A lone number or tick keeps its order but sits where the reader starts.
  if (!/\p{L}/u.test(plain)) className += ' follow';
  if (parts.length === 1) return <p dir={dir} className={`content ${className}`} style={style}>{text}</p>;
  return (
    <div dir={dir} className={`content ${className}`} style={style}>
      {richParts(text)}
    </div>
  );
}

export function FigureByKey({ name, display }) {
  const { t } = useApp();
  const figure = useContext(Figures).get(name);
  return figure ? <FigureView figure={display ? { ...figure, display } : figure} /> : <span className="figure-missing t-body-small muted"><Icon name="image_outlined" size={18} />{t('figureMissing')}</span>;
}

/**
 * The server already cleans every drawing. This second pass keeps a mistake
 * there from ever running code here.
 */
function safeFragment(markup) {
  const holder = document.createElement('template');
  holder.innerHTML = markup;
  for (const element of holder.content.querySelectorAll('*')) {
    if (/^(script|style|iframe|object|embed|img|image|foreignobject|form|link|meta|base|template|animate|set)$/i.test(element.localName)) { element.remove(); continue; }
    for (const { name, value } of [...element.attributes]) {
      if (/^on/i.test(name) || (/href$/i.test(name) && !value.startsWith('#')) || (name === 'style' && /url\s*\(\s*['"]?\s*[^#'"\s]|expression/i.test(value))) element.removeAttribute(name);
    }
  }
  return holder.content;
}

/** Kept apart from the page, so its class names and ours never mix. */
function Drawing({ content }) {
  const host = useRef(null);
  useEffect(() => {
    const root = host.current.shadowRoot ?? host.current.attachShadow({ mode: 'open' });
    const base = document.createElement('style');
    base.textContent = ':host{display:block;--fig-ink:#3a2430;--fig-bg:#fff;--fig-accent:#8e3b52;--fig-land:#356c54;--fig-water:#2f5d78;font-family:PlexArabic,system-ui,sans-serif;line-height:1.6}svg{display:block;max-width:100%;height:auto;margin:auto}table{border-collapse:collapse;max-width:100%}';
    root.replaceChildren(base, safeFragment(content));
  }, [content]);
  return <div ref={host} />;
}

/** A large drawing opens on its middle, not on an empty corner. */
const centre = (box) => {
  if (box) requestAnimationFrame(() => box.scrollTo?.({ left: (box.scrollWidth - box.clientWidth) / (getComputedStyle(box).direction === 'rtl' ? -2 : 2) }));
};

export function FigureView({ figure }) {
  const { t } = useApp();
  const [open, setOpen] = useState(false);
  const label = figure.title || figure.alt_text || t('figure');
  const page = useMemo(() => (figure.format === 'interactive' ? prepareDocument(figure.content) : null), [figure]);
  const drawing = page
    ? <iframe title={label} srcDoc={page} sandbox={FRAME_PERMISSIONS} referrerPolicy="no-referrer" />
    : <div role="img" aria-label={figure.alt_text || label}><Drawing content={figure.content} /></div>;
  return (
    <figure className={`figure ${figure.display}`}>
      {figure.title && <figcaption className="t-title-small" dir="auto">{figure.title}</figcaption>}
      <div className="figure-paper">{drawing}</div>
      {figure.caption && <figcaption className="t-body-small muted" dir="auto">{figure.caption}</figcaption>}
      {(page || figure.display !== 'inline') && <Button variant="text" className="figure-zoom" iconSize={16} icon="zoom_out_map_filled" onClick={() => setOpen(true)}>{t('figureZoom')}</Button>}
      {open && (
        <Dialog title={label} wide onClose={() => setOpen(false)} actions={<Button variant="text" onClick={() => setOpen(false)}>{t('close')}</Button>}>
          {page ? <div className="figure-paper figure-page">{drawing}</div> : <div className="figure-paper figure-large" tabIndex={0} ref={centre}><div><Drawing content={figure.content} /></div></div>}
        </Dialog>
      )}
    </figure>
  );
}
