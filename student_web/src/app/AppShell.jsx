import { useEffect, useRef } from 'react';
import { NavLink, Navigate, Outlet, useLocation } from 'react-router-dom';
import { useApp } from '../core/l10n.js';
import { Icon } from '../ui/index.jsx';
import { WIDE } from '../ui/manuscript.jsx';
import { useMedia } from '../ui/useMedia.js';
import { useOnline } from '../ui/useOnline.js';
import { useSession } from '../features/auth/session.js';
import { Drawer } from './Drawer.jsx';

const TABS = [
  { to: '/home', label: 'home', icon: 'home_outlined', active: 'home_rounded' },
  { to: '/subjects', label: 'navSubjects', icon: 'auto_stories_outlined', active: 'auto_stories_filled' },
  { to: '/exams', label: 'exams', icon: 'inventory_2_outlined', active: 'inventory_2_filled' },
  { to: '/practice', label: 'practice', icon: 'edit_note_outlined', active: 'edit_note_filled' },
  { to: '/wallet', label: 'wallet', icon: 'account_balance_wallet_outlined', active: 'account_balance_wallet_filled' },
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

/** `pushed` pages cover the tabs on a phone, as in the phone app. */
export function AppShell({ pushed = false }) {
  const { t } = useApp();
  const wide = useMedia(WIDE);
  return (
    <div className={`shell ${pushed ? 'pushed' : ''}`}>
      <a className="skip-link" href="#content">{t('skipToContent')}</a>
      <Drawer pinned={wide} />
      <main id="content"><OfflineBanner /><Outlet /></main>
      {!wide && !pushed && (
        <nav className="tabs" aria-label={t('mainMenu')}>
          {TABS.map((tab) => (
            <NavLink key={tab.to} to={tab.to}>{({ isActive }) => <><Icon name={isActive ? tab.active : tab.icon} size={22} /><span>{t(tab.label)}</span></>}</NavLink>
          ))}
        </nav>
      )}
    </div>
  );
}

/**
 * Pages that open with or without an account, such as the activities. On a
 * phone they cover the tabs; a wide screen keeps its menu.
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
