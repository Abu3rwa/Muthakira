import { useEffect, useRef } from 'react';
import { NavLink, Navigate, Outlet, useLocation } from 'react-router-dom';
import { useApp } from '../core/l10n.js';
import { AppMark, Icon } from '../ui/index.jsx';
import { useOnline } from '../ui/useOnline.js';
import { useSession } from '../features/auth/session.js';

const TABS = [
  { to: '/home', label: 'home', icon: 'home_outlined', active: 'home_rounded' },
  { to: '/exams', label: 'exams', icon: 'menu_book_outlined', active: 'menu_book_rounded' },
  { to: '/practice', label: 'practice', icon: 'edit_note_outlined', active: 'edit_note_rounded' },
  { to: '/wallet', label: 'wallet', icon: 'account_balance_wallet_outlined', active: 'account_balance_wallet_rounded' },
  { to: '/profile', label: 'profile', icon: 'person_outline_rounded', active: 'person_rounded' },
];

export function OfflineBanner() {
  const { t } = useApp();
  return useOnline() ? null : <div className="offline t-body-small" role="status"><Icon name="cloud_off_rounded" size={18} />{t('offlineBanner')}</div>;
}

/** Moving to another screen starts at its top; going back returns to the old place. */
export function useScrollMemory() {
  const { key } = useLocation();
  const places = useRef(new Map());
  useEffect(() => {
    const top = places.current.get(key) ?? 0;
    window.scrollTo(0, top);
    const remember = () => places.current.set(key, window.scrollY);
    window.addEventListener('scroll', remember, { passive: true });
    return () => window.removeEventListener('scroll', remember);
  }, [key]);
}

export function AppShell({ pushed = false }) {
  const { t } = useApp();
  return (
    <div className={pushed ? 'shell pushed' : 'shell'}>
      <a className="skip-link" href="#content">{t('skipToContent')}</a>
      <nav className="nav" aria-label={t('mainMenu')}>
        <div className="nav-brand"><AppMark size={40} /><span className="t-title-large">{t('appName')}</span></div>
        {TABS.map((tab) => (
          <NavLink key={tab.to} to={tab.to}>
            {({ isActive }) => <><span className="pill"><Icon name={isActive ? tab.active : tab.icon} size={22} /></span><span className="nav-label">{t(tab.label)}</span></>}
          </NavLink>
        ))}
      </nav>
      <main id="content"><OfflineBanner /><Outlet /></main>
    </div>
  );
}

/**
 * Pages that open with or without an account, such as the activities. On a
 * phone they cover the tabs, as in the phone app; a wide screen keeps its menu.
 */
export function OpenFrame() {
  const { status } = useSession();
  return status === 'signedIn' ? <AppShell pushed /> : <main id="content"><OfflineBanner /><Outlet /></main>;
}

/** Sends a visitor to sign in and brings them back to the page they wanted. */
export function RequireStudent() {
  const { status } = useSession();
  const location = useLocation();
  if (status === 'blocked') return <Navigate to="/blocked" replace />;
  if (status !== 'signedIn') return <Navigate to="/welcome" replace state={{ from: `${location.pathname}${location.search}` }} />;
  return <Outlet />;
}

/** Sign-in pages are only for visitors. */
export function VisitorsOnly() {
  const { status } = useSession();
  const location = useLocation();
  if (status === 'blocked') return <Navigate to="/blocked" replace />;
  if (status === 'signedIn') return <Navigate to={location.state?.from ?? '/home'} replace />;
  return <Outlet />;
}
