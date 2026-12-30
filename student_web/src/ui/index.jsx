import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { Link, useNavigate } from 'react-router-dom';
import { contentDirection, isolateLtr } from '../core/bidi.js';
import { toWesternDigits } from '../core/digits.js';
import { failureMessage } from '../core/errors.js';
import { useApp } from '../core/l10n.js';
import { createStore, useStore } from '../core/store.js';
import { Chevron, Icon } from './Icon.jsx';

export { Chevron, Icon };

export const Spinner = ({ large = false, label }) => (
  <span className={`spinner ${large ? 'large' : ''}`} role={label ? 'status' : undefined} aria-label={label} />
);

/** One button for every weight. While busy it keeps its size, so nothing jumps. */
export function Button({ variant = 'filled', icon, loading = false, wide = variant !== 'text', to, danger, className = '', children, disabled, iconSize = 20, ...rest }) {
  const classes = `btn ${variant} ${wide ? 'wide' : ''} ${danger ? 'danger' : ''} ${loading ? 'busy' : ''} ${variant === 'text' ? 't-label-large' : 't-title-medium'} ${className}`;
  const content = <>{icon && <Icon name={icon} size={iconSize} />}<span>{children}</span>{loading && <Spinner />}</>;
  if (to && !disabled) return <Link className={classes} to={to} {...rest}>{content}</Link>;
  return <button type="button" className={classes} disabled={disabled || loading} aria-busy={loading || undefined} {...rest}>{content}</button>;
}

export const IconButton = ({ icon, label, size = 22, tonal, ...rest }) => (
  <button type="button" className={`icon-btn ${tonal ? 'tonal' : ''}`} aria-label={label} title={label} {...rest}><Icon name={icon} size={size} /></button>
);

export function TextField({
  label, value, onChange, error, hint, helper, type = 'text', multiline = false, rows = 4, dir, westernDigits = false, icon, suffix, maxLength, disabled, onEnter, ...rest
}) {
  const id = useId();
  const note = error ?? helper;
  const Tag = multiline ? 'textarea' : 'input';
  const change = (event) => onChange(westernDigits ? toWesternDigits(event.target.value) : event.target.value);
  return (
    <div className={`field ${error ? 'invalid' : ''} ${disabled ? 'off' : ''}`}>
      <div className={`field-box ${multiline ? 'tall' : ''} ${icon ? 'with-icon' : ''}`}>
        {icon && <Icon name={icon} className="field-icon" />}
        <Tag
          id={id} className="field-input" value={value} onChange={change} placeholder={hint || ' '} dir={dir} maxLength={maxLength}
          disabled={disabled} aria-invalid={Boolean(error)} aria-describedby={note ? `${id}-note` : undefined}
          onKeyDown={onEnter && !multiline ? (event) => { if (event.key === 'Enter' && !event.nativeEvent.isComposing) { event.preventDefault(); onEnter(); } } : undefined}
          {...(multiline ? { rows } : { type })} {...rest}
        />
        <label className="field-label t-body-medium" htmlFor={id}>{label}</label>
        {suffix}
      </div>
      {note && <span id={`${id}-note`} className="field-note t-body-small" role={error ? 'alert' : undefined}>{note}</span>}
    </div>
  );
}

export function PasswordField(props) {
  const { t } = useApp();
  const [shown, setShown] = useState(false);
  return (
    <TextField
      {...props} type={shown ? 'text' : 'password'}
      suffix={<IconButton icon={shown ? 'visibility_off_outlined' : 'visibility_outlined'} label={shown ? t('hidePassword') : t('showPassword')} aria-pressed={shown} onClick={() => setShown(!shown)} />}
    />
  );
}

export function SelectField({ label, value, options, onChange, error, hint, noneLabel, icon }) {
  const id = useId();
  return (
    <div className={`field ${error ? 'invalid' : ''}`}>
      <div className={`field-box ${icon ? 'with-icon' : ''}`}>
        {icon && <Icon name={icon} className="field-icon" />}
        <select id={id} className="field-input" value={value ?? ''} aria-invalid={Boolean(error)} onChange={(event) => onChange(event.target.value || null)}>
          <option value="" disabled={!noneLabel}>{noneLabel ?? hint ?? ''}</option>
          {options.map((option) => <option key={option.value} value={option.value}>{option.label}</option>)}
        </select>
        <label className={`field-label t-body-medium up`} htmlFor={id}>{label}</label>
        <Icon name="arrow_drop_down_filled" className="select-arrow" />
      </div>
      {error && <span className="field-note t-body-small" role="alert">{error}</span>}
    </div>
  );
}

export const Segmented = ({ label, options, value, onChange, wide }) => (
  <div className={`segmented t-label-large ${wide ? 'wide' : ''}`} role="radiogroup" aria-label={label}>
    {options.map((option) => (
      <button key={option.value} type="button" role="radio" aria-checked={option.value === value} onClick={() => onChange(option.value)}>
        {option.icon && <Icon name={option.icon} size={18} />}{option.label}
      </button>
    ))}
  </div>
);

export const Checkbox = ({ checked, onChange, children }) => (
  <label className="check"><input type="checkbox" checked={checked} onChange={(event) => onChange(event.target.checked)} /><span>{children}</span></label>
);

export const Switch = ({ checked, onChange, label, hint, icon, disabled }) => (
  <label className={`switch-row ${disabled ? 'off' : ''}`}>
    {icon && <span className="muted"><Icon name={icon} /></span>}
    <span className="grow"><span className="t-body-large" style={{ display: 'block' }}>{label}</span>{hint && <span className="t-body-small muted">{hint}</span>}</span>
    <input type="checkbox" role="switch" checked={checked} disabled={disabled} onChange={(event) => onChange(event.target.checked)} />
  </label>
);

export const Card = ({ children, className = '', pad = true, ...rest }) => <div className={`card ${pad ? 'pad' : ''} ${className}`} {...rest}>{children}</div>;
export const Badge = ({ tone = '', icon, children }) => <span className={`badge t-label-small ${tone}`}>{icon && <Icon name={icon} size={14} />}{children}</span>;

export const SectionHeader = ({ title, action }) => (
  <div className="row" style={{ paddingBlockEnd: 'var(--space-sm)' }}><h2 className="t-title-medium grow">{title}</h2>{action}</div>
);

export function Tile({ icon, title, subtitle, to, onClick, danger, chevron = true, trailing }) {
  const content = (
    <>
      {icon && <Icon name={icon} />}
      <span className="grow"><span className="t-body-large" style={{ display: 'block' }}>{title}</span>{subtitle && <span className="t-body-small muted">{subtitle}</span>}</span>
      {trailing ?? (chevron && <span className="muted"><Chevron /></span>)}
    </>
  );
  const classes = `tile ${danger ? 'danger' : ''}`;
  return to ? <Link className={classes} to={to}>{content}</Link> : <button type="button" className={classes} onClick={onClick}>{content}</button>;
}

export const Notice = ({ tone = 'info', icon = 'info_outline_rounded', children }) => (
  <div className={`notice t-body-small ${tone}`}><Icon name={icon} size={20} /><div className="grow">{children}</div></div>
);

/** Text that keeps its own direction: an English question reads left to right in an Arabic app. */
export const ContentText = ({ as: Tag = 'span', children, className = '', ...rest }) => <Tag dir={contentDirection(children)} className={className} {...rest}>{children}</Tag>;

export function CopyField({ label, value, display, strong, mono }) {
  const { t } = useApp();
  return (
    <div className={`copy-field ${strong ? 'strong' : ''} ${mono ? 'mono' : ''}`}>
      <div className="grow">
        <div className={`t-label-medium ${strong ? '' : 'muted'}`}>{label}</div>
        <div dir="ltr" className={strong ? 't-headline-small' : 't-title-medium'} style={{ width: 'fit-content' }}>{isolateLtr(display ?? value)}</div>
      </div>
      <IconButton icon="copy_rounded" label={t('copy')} tonal onClick={() => copyText(value).then((ok) => ok && snack(t('copied')))} />
    </div>
  );
}

export async function copyText(value) {
  try {
    await navigator.clipboard.writeText(value);
    return true;
  } catch {
    const area = Object.assign(document.createElement('textarea'), { value });
    area.style.cssText = 'position:fixed;opacity:0';
    document.body.append(area);
    area.select();
    const done = document.execCommand?.('copy') ?? false;
    area.remove();
    return done;
  }
}

/* ----------------------------------------------------------------- states */

export const EmptyView = ({ title, message, icon = 'inbox_outlined', children }) => (
  <div className="empty gap-md">
    <span style={{ color: 'var(--outline)' }}><Icon name={icon} size={56} /></span>
    <div className="stack gap-xs"><p className="t-title-medium">{title}</p>{message && <p className="t-body-medium muted">{message}</p>}</div>
    {children}
  </div>
);

export function ErrorView({ failure, onRetry, compact = false }) {
  const { t } = useApp();
  if (compact) {
    return (
      <div className="row" style={{ padding: 'var(--space-md)' }} role="alert">
        <span className="error-text"><Icon name="error_outline_filled" /></span>
        <span className="t-body-medium grow">{failureMessage(t, failure)}</span>
        {onRetry && <Button variant="text" onClick={onRetry}>{t('retry')}</Button>}
      </div>
    );
  }
  return (
    <div role="alert">
      <EmptyView title={t('errorTitle')} message={failureMessage(t, failure)} icon={failure.isOffline ? 'wifi_off_outlined' : 'error_outline_filled'}>
        {onRetry && <Button wide={false} icon="refresh_filled" onClick={onRetry}>{t('retry')}</Button>}
      </EmptyView>
    </div>
  );
}

/** Lists show grey shapes first, then say the server is waking if it is slow. */
export function Loading({ count = 3, lines = 3, wakeAfter = 6000 }) {
  const { t } = useApp();
  const [slow, setSlow] = useState(false);
  useEffect(() => {
    const timer = setTimeout(() => setSlow(true), wakeAfter);
    return () => clearTimeout(timer);
  }, [wakeAfter]);
  return (
    <div className="stack gap-sm" role="status" aria-label={t('loading')}>
      {slow && <Notice icon="hourglass_top_rounded"><strong>{t('serverWaking')}</strong> {t('serverWakingHint')}</Notice>}
      {Array.from({ length: count }, (_, index) => (
        <Card key={index} className="stack gap-xs">
          <div className="skeleton" style={{ width: 140, height: 18, marginBlockEnd: 4 }} />
          {Array.from({ length: lines }, (_, line) => <div key={line} className="skeleton" style={{ height: 12, width: line % 2 ? 200 : '100%', maxWidth: '100%' }} />)}
        </Card>
      ))}
    </div>
  );
}

/* ----------------------------------------------------------------- frames */

export function useBack(fallback = '/') {
  const navigate = useNavigate();
  return useCallback(() => {
    if (window.history.state?.idx > 0) navigate(-1);
    else navigate(fallback, { replace: true });
  }, [navigate, fallback]);
}

export function usePageTitle(title) {
  const { t } = useApp();
  useEffect(() => { document.title = title ? `${title} · ${t('appName')}` : t('appName'); }, [title, t]);
}

export function Page({ title, back, actions, children }) {
  const { t } = useApp();
  const goBack = useBack(typeof back === 'string' ? back : '/');
  usePageTitle(title);
  return (
    <>
      <header className={`app-bar ${back ? 'has-back' : ''}`}>
        {back && <IconButton icon="arrow_back_rounded" label={t('back')} onClick={goBack} />}
        <h1 className="t-title-large">{title}</h1>
        {actions && <div className="actions">{actions}</div>}
      </header>
      <div className="page-body">{children}</div>
    </>
  );
}

/** Signed-out forms stay readable on a big screen but never stretch. */
export function AuthPage({ title, subtitle, back, footer, children }) {
  const { t } = useApp();
  const goBack = useBack(back ?? '/welcome');
  usePageTitle(title);
  return (
    <main id="content" className="auth-page">
      {back && <div style={{ marginInlineStart: -12 }}><IconButton icon="arrow_back_rounded" label={t('back')} onClick={goBack} /></div>}
      <div className="stack gap-xs center" style={{ paddingBlock: 'var(--space-xs) var(--space-lg)' }}>
        <h1 className="t-headline-small">{title}</h1>
        {subtitle && <p className="t-body-medium muted">{subtitle}</p>}
      </div>
      {children}
      {footer && <div className="row wrap" style={{ justifyContent: 'center', gap: 0, paddingBlockStart: 'var(--space-lg)' }}>{footer}</div>}
    </main>
  );
}

export const AppMark = ({ size = 48 }) => (
  <div className="mark" style={{ width: size, height: size, borderRadius: size * 0.28 }}><Icon name="menu_book_rounded" size={size * 0.56} /></div>
);

/* ----------------------------------------------------- dialogs and snacks */

const FOCUSABLE = 'a[href], button:not(:disabled), input:not(:disabled), select, textarea, [tabindex="0"]';

export function Modal({ label, onClose, className, bottom, scrim = bottom ? 'bottom' : '', children }) {
  const box = useRef(null);
  const close = useRef(onClose);
  close.current = onClose;
  useEffect(() => {
    const before = document.activeElement;
    const overflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    (box.current.querySelector('[data-autofocus]') ?? box.current.querySelector(FOCUSABLE) ?? box.current).focus();
    const keys = (event) => {
      if (event.key === 'Escape') close.current?.();
      if (event.key !== 'Tab') return;
      const items = [...box.current.querySelectorAll(FOCUSABLE)];
      const edge = event.shiftKey ? items[0] : items.at(-1);
      if (items.length && document.activeElement === edge) {
        event.preventDefault();
        (event.shiftKey ? items.at(-1) : items[0]).focus();
      }
    };
    document.addEventListener('keydown', keys);
    return () => {
      document.removeEventListener('keydown', keys);
      document.body.style.overflow = overflow;
      before?.focus?.();
    };
  }, []);
  return createPortal(
    <div className={`scrim ${scrim}`} onMouseDown={(event) => { if (event.target === event.currentTarget) onClose?.(); }}>
      <div ref={box} className={className} role="dialog" aria-modal="true" aria-label={label} tabIndex={-1}>{children}</div>
    </div>, document.body);
}

export const Dialog = ({ title, onClose, actions, wide, children }) => (
  <Modal label={title} onClose={onClose} className={wide ? 'dialog wide' : 'dialog'}>
    <h2 className="t-title-large" style={{ paddingBlockEnd: 'var(--space-md)' }}>{title}</h2>
    <div className="t-body-medium stack gap-sm">{children}</div>
    <div className="actions">{actions}</div>
  </Modal>
);

export const Sheet = ({ title, onClose, className = '', children }) => (
  <Modal label={title} onClose={onClose} className={`sheet ${className}`} bottom>
    {title && <h2 className="t-title-large" style={{ paddingBlockEnd: 'var(--space-md)' }}>{title}</h2>}
    {children}
  </Modal>
);

export function ConfirmDialog({ title, body, confirm, onConfirm, onClose, danger, busy, children }) {
  const { t } = useApp();
  return (
    <Dialog title={title} onClose={busy ? undefined : onClose} actions={(
      <>
        <Button variant="text" onClick={onClose} disabled={busy} data-autofocus>{t('cancel')}</Button>
        <Button wide={false} danger={danger} onClick={onConfirm} loading={busy}>{confirm}</Button>
      </>
    )}>{body && <p>{body}</p>}{children}</Dialog>
  );
}

const snacks = createStore(null);
let snackTimer;
export function snack(message, duration = 4000) {
  clearTimeout(snackTimer);
  snacks.set(() => ({ message, id: Date.now() }));
  snackTimer = setTimeout(() => snacks.set(() => null), duration);
}
export function SnackHost() {
  const current = useStore(snacks);
  return <div role="status" aria-live="polite">{current && <div key={current.id} className="snack t-body-medium">{current.message}</div>}</div>;
}
