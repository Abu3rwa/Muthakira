import { useEffect, useId, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { useApp } from '../core/l10n.js';
import { setPref, usePrefs } from '../core/prefs.js';
import { createStore, useStore } from '../core/store.js';
import { Icon, Spinner, useBack, usePageTitle } from './index.jsx';
import { useMedia } from './useMedia.js';

/** The side menu is a drawer on a phone and stays in view on a wide screen. */
export const WIDE = '(min-width: 900px)';
const menu = createStore({ open: false });
export const useMenu = () => useStore(menu).open;
export const setMenu = (open) => menu.set({ open });

/** Eight-pointed stars, drawn with a line only, so they read as a watermark. */
export function Stars({ size }) {
  const id = useId();
  return (
    <svg className="stars" width={size} height={size} aria-hidden="true">
      <pattern id={id} x="-17" y="-17" width="34" height="34" patternUnits="userSpaceOnUse">
        <g fill="none" stroke="currentColor" strokeWidth="1.2" transform="translate(17 17)">
          <rect x="-8" y="-8" width="16" height="16" /><rect x="-8" y="-8" width="16" height="16" transform="rotate(45)" />
        </g>
      </pattern>
      <rect width="100%" height="100%" fill={`url(#${id})`} />
    </svg>
  );
}

export const Flourish = () => (
  <svg className="flourish" width="120" height="8" viewBox="0 0 120 8" overflow="visible" aria-hidden="true">
    <path d="M0 4C40.8 .4 79.2 7.6 120 4" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" /><circle cx="0" cy="4" r="2" fill="currentColor" />
  </svg>
);

const shown = new Set();
/** Fades a part in the first time it is shown, not on every visit. */
export function Enter({ name, delay = 0, children, className = '', ...rest }) {
  const [first] = useState(() => !shown.has(name));
  useEffect(() => { shown.add(name); }, [name]);
  return <div className={`${first ? 'enter' : ''} ${className}`} style={first && delay ? { animationDelay: `${delay}ms` } : undefined} {...rest}>{children}</div>;
}

export const TopAction = ({ icon, label, badge, size = 19, ...rest }) => (
  <button type="button" className="top-action" aria-label={label} title={label} {...rest}><span className={badge ? 'marked' : ''}><Icon name={icon} size={size} /></span></button>
);

/** A tap swaps light and dark; holding it also offers the system's choice. */
export function ThemeToggle() {
  const { t } = useApp();
  const { theme } = usePrefs();
  const [open, setOpen] = useState(false);
  const holding = useRef(null);
  const held = useRef(false);
  const spot = useRef(null);
  const systemDark = useMedia('(prefers-color-scheme: dark)');
  const dark = theme === 'dark' || (theme === 'system' && systemDark);
  useEffect(() => {
    if (!open) return undefined;
    const close = (event) => { if (event.key === 'Escape' || (event.type === 'pointerdown' && !spot.current?.contains(event.target))) setOpen(false); };
    document.addEventListener('pointerdown', close);
    document.addEventListener('keydown', close);
    return () => { document.removeEventListener('pointerdown', close); document.removeEventListener('keydown', close); };
  }, [open]);
  const release = () => clearTimeout(holding.current);
  useEffect(() => release, []);
  return (
    <div className="theme-spot" ref={spot}>
      <button
        type="button" className="top-action" aria-label={t(dark ? 'themeSwitchToLight' : 'themeSwitchToDark')} title={t(dark ? 'themeSwitchToLight' : 'themeSwitchToDark')}
        onPointerDown={() => { held.current = false; holding.current = setTimeout(() => { held.current = true; setOpen(true); }, 500); }}
        onPointerUp={release} onPointerLeave={release} onPointerCancel={release}
        onContextMenu={(event) => { event.preventDefault(); release(); held.current = true; setOpen(true); }}
        onClick={() => { if (held.current) { held.current = false; return; } setPref('theme', dark ? 'light' : 'dark'); }}
      >
        <span><span key={String(dark)} className={`turn-in ${dark ? 'gold-deep' : 'gold-ink'}`}><Icon name={dark ? 'light_mode_outlined' : 'dark_mode_outlined'} size={18} /></span></span>
      </button>
      {open && (
        <div className="pop-menu t-body-medium" role="menu" aria-label={t('appearance')}>
          {[['light', 'themeLight'], ['dark', 'themeDark'], ['system', 'themeSystem']].map(([value, label]) => (
            <button key={value} type="button" role="menuitemradio" aria-checked={theme === value} onClick={() => { setPref('theme', value); setOpen(false); }}><Icon name="check_rounded" size={20} />{t(label)}</button>
          ))}
        </div>
      )}
    </div>
  );
}

export function useScrolledPast(distance) {
  const [past, setPast] = useState(false);
  useEffect(() => {
    const look = () => setPast(window.scrollY > distance);
    look();
    window.addEventListener('scroll', look, { passive: true });
    return () => window.removeEventListener('scroll', look);
  }, [distance]);
  return past;
}

/**
 * A page of the library: a paper bar with round buttons, and a hairline once
 * the page has moved. `menu` opens the side menu, `back` goes back.
 */
export function LibraryPage({ title, name = title, menu: hasMenu, back, actions, fadeTitle, className = '', children }) {
  const { t } = useApp();
  const wide = useMedia(WIDE);
  const goBack = useBack(typeof back === 'string' ? back : '/home');
  const ruled = useScrolledPast(2);
  const past = useScrolledPast(80);
  usePageTitle(name);
  const away = fadeTitle && !past;
  return (
    <>
      <header className={`lib-bar ${ruled ? 'ruled' : ''}`}>
        <div>
          {back ? <span className="lead"><TopAction icon="arrow_back_rounded" label={t('back')} onClick={goBack} /></span>
            : hasMenu && !wide ? <span className="lead"><TopAction icon="menu_rounded" label={t('menuOpen')} aria-haspopup="dialog" onClick={() => setMenu(true)} /></span> : <span className="no-lead" />}
          {title ? <h1 className={`m-screen-title ${away ? 'away' : ''}`} dir={fadeTitle ? 'auto' : undefined}>{title}</h1> : <h1 className="grow"><span className="sr-only">{name}</span></h1>}
          {actions}
          <ThemeToggle />
        </div>
      </header>
      <div className={`lib-body ${className}`}>{children}</div>
    </>
  );
}

export const GoldProgress = ({ value, label }) => {
  const width = `${Math.round(Math.min(1, Math.max(0, Number.isFinite(value) ? value : 0)) * 100)}%`;
  return <span className="gold-progress" role={label ? 'img' : undefined} aria-label={label}><span style={{ width }} /></span>;
};

export const BookCover = ({ family, title, status, progress, icon = 'menu_book_outlined' }) => (
  <span className="book-shadow" style={{ display: 'block', width: 88 }}>
    <span className={`book book-${family}`}>
      <Icon name={icon} size={16} />
      {title && <span className="m-book-title" dir="auto">{title}</span>}
      {status && <span className="status">{status}</span>}
      {progress !== undefined && <GoldProgress value={progress} />}
    </span>
  </span>
);

export const Plank = () => <div className="plank" aria-hidden="true" />;

export const SectionRule = ({ title, meta, as: Tag = 'h2' }) => <div className="section-rule"><Tag className="m-section-title">{title}</Tag>{meta && <span className="ms-label">{meta}</span>}</div>;

export const LibraryChip = ({ icon, selected, children, role, ...rest }) => (
  <button type="button" className="lib-chip" role={role} aria-pressed={role ? undefined : Boolean(selected)} aria-checked={role ? Boolean(selected) : undefined} {...rest}><span>{icon && <Icon name={icon} size={15} />}{children}</span></button>
);

export function LibrarySearch({ value, onChange, label, autoFocus }) {
  const { t } = useApp();
  return (
    <div className="lib-search" role="search">
      <Icon name="search_rounded" size={19} />
      <input type="search" value={value} aria-label={label} placeholder={label} autoFocus={autoFocus} onChange={(event) => onChange(event.target.value)} />
      {value && <button type="button" className="icon-btn" aria-label={t('clearSearch')} onClick={() => onChange('')}><Icon name="close_rounded" size={18} /></button>}
    </div>
  );
}

export function RecordButton({ icon, coin, to, loading, children, disabled, ...rest }) {
  const content = <>{icon && <span className={coin ? 'gold' : ''}><Icon name={icon} size={19} /></span>}<span>{children}</span>{loading && <Spinner />}</>;
  if (to && !disabled) return <Link className="record-btn" to={to} {...rest}>{content}</Link>;
  return <button type="button" className={`record-btn ${loading ? 'busy' : ''}`} disabled={disabled || loading} aria-busy={loading || undefined} {...rest}>{content}</button>;
}

export const OutlineAction = ({ icon, to, children, ...rest }) => {
  const content = <>{icon && <Icon name={icon} size={17} />}<span>{children}</span></>;
  return to ? <Link className="outline-btn" to={to} {...rest}>{content}</Link> : <button type="button" className="outline-btn" {...rest}>{content}</button>;
};

export const LibraryEmpty = ({ icon, title, body, children }) => (
  <div className="lib-empty"><span className="gold-deep"><Icon name={icon} size={44} /></span><h2 className="m-screen-title">{title}</h2><p className="m-label">{body}</p>{children}</div>
);

/** Which of the five covers a subject wears. The same name always wears the same one. */
const FAMILIES = {
  arabic: 'maroon', islamic_education: 'maroon', christian_education: 'maroon', english: 'plum', computer_studies: 'plum', engineering_sciences: 'plum',
  biology: 'teal', chemistry: 'teal', agricultural_sciences: 'teal', history: 'ochre', geography: 'ochre', commercial_studies: 'ochre', family_sciences: 'ochre',
  mathematics: 'indigo', physics: 'indigo',
};
const ROUND = ['maroon', 'plum', 'teal', 'ochre', 'indigo'];
export const bookFamily = (name, family) => FAMILIES[family] ?? ROUND[[...Array(String(name ?? '').length).keys()].reduce((sum, at) => sum + String(name).charCodeAt(at), 0) % ROUND.length];
