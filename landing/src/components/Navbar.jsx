import { useEffect, useRef, useState } from 'react';
import { content } from '../content/ar';
import { Icon } from './ui/Icon';
import { Button } from './ui/Button';
import { useTheme } from '../hooks/useTheme';

const { brand, nav, download } = content;

export function Navbar() {
  const { theme, toggle } = useTheme();
  const [open, setOpen] = useState(false);
  const panelRef = useRef(null);
  const triggerRef = useRef(null);

  useEffect(() => {
    if (!open) return undefined;
    const panel = panelRef.current;
    const focusable = panel
      ? Array.from(panel.querySelectorAll('a[href], button:not([disabled])'))
      : [];
    focusable[0]?.focus();

    const onKeyDown = (event) => {
      if (event.key === 'Escape') {
        setOpen(false);
        triggerRef.current?.focus();
        return;
      }
      if (event.key !== 'Tab' || focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };

    document.addEventListener('keydown', onKeyDown);
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = previousOverflow;
    };
  }, [open]);

  const close = () => {
    setOpen(false);
    triggerRef.current?.focus();
  };

  const themeLabel = theme === 'dark' ? nav.themeLight : nav.themeDark;

  return (
    <>
      <header className="site-header">
        <div className="container site-header__inner">
          <a className="logo" href="/#top" aria-label={brand.name}>
            <span className="logo__mark">
              <img src="/logo.png" alt="" width="38" height="38" />
            </span>
            <span className="logo__text">
              <span className="logo__name">{brand.name}</span>
              <span className="logo__tag">{brand.tagline}</span>
            </span>
          </a>

          <nav className="nav" aria-label={nav.primary}>
            <ul className="nav__list">
              {nav.links.map((link) => (
                <li key={link.id}>
                  <a className="nav__link" href={link.href || `/#${link.id}`}>
                    {link.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <div className="site-header__actions">
            <button
              type="button"
              className="theme-toggle"
              onClick={toggle}
              aria-label={themeLabel}
              title={themeLabel}
            >
              <Icon name={theme === 'dark' ? 'sun' : 'moon'} size={20} />
            </button>
            <Button className="header-download" size="sm" href={download.apkUrl}>
              <Icon name="download" size={17} />
              {nav.download}
            </Button>
            <button
              ref={triggerRef}
              type="button"
              className="menu-btn"
              aria-expanded={open}
              aria-controls="mobile-drawer"
              aria-label={nav.menuLabel}
              onClick={() => setOpen(true)}
            >
              <Icon name="menu" size={21} />
            </button>
          </div>
        </div>
      </header>

      {open ? (
        <div
          className="drawer"
          id="mobile-drawer"
          role="dialog"
          aria-modal="true"
          aria-label={nav.menuLabel}
        >
          <button
            type="button"
            className="drawer__overlay"
            aria-label={nav.menuClose}
            tabIndex={-1}
            onClick={close}
          />
          <div className="drawer__panel" ref={panelRef}>
            <div className="drawer__head">
              <span className="logo">
                <span className="logo__mark">
                  <img src="/logo.png" alt="" width="38" height="38" />
                </span>
                <span className="logo__text">
                  <span className="logo__name">{brand.name}</span>
                  <span className="logo__tag">{brand.tagline}</span>
                </span>
              </span>
              <button type="button" className="icon-btn" aria-label={nav.menuClose} onClick={close}>
                <Icon name="close" size={20} />
              </button>
            </div>

            <nav className="drawer__nav" aria-label={nav.primary}>
              {nav.links.map((link) => (
                <a key={link.id} className="drawer__link" href={link.href || `/#${link.id}`} onClick={close}>
                  {link.label}
                </a>
              ))}
            </nav>

            <div className="drawer__foot">
              <Button href={download.apkUrl} onClick={close}>
                <Icon name="download" size={18} />
                {download.label}
              </Button>
              <Button variant="gold" href={content.webApp.href} onClick={close}>
                {content.webApp.label}
              </Button>
              <p className="hero__micro">{download.sizeNote}</p>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
