import { useEffect, useRef, useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { useApp } from '../core/l10n.js';
import { setPref, usePrefs } from '../core/prefs.js';
import { signOut, useSession } from '../features/auth/session.js';
import { classLabel, streamLabel } from '../features/profile/labels.js';
import { useWallet } from '../features/wallet/wallet.js';
import { ConfirmDialog, Icon, Modal } from '../ui/index.jsx';
import { Stars, setMenu, useMenu } from '../ui/manuscript.jsx';

const at = (path, root) => path === root || path.startsWith(`${root}/`);
const GROUPS = [
  ['drawerStudy', [
    { to: '/home', icon: 'home_outlined', label: 'home' },
    { to: '/subjects', icon: 'auto_stories_outlined', label: 'navSubjects' },
    { to: '/exams', icon: 'inventory_2_outlined', label: 'exams' },
    { to: '/practice', icon: 'edit_note_outlined', label: 'practice', on: (path) => at(path, '/practice') && !at(path, '/practice/materials') },
    { to: '/activities', icon: 'widgets_outlined', label: 'activitiesTitle' },
    { to: '/practice/materials', icon: 'summarize_outlined', label: 'homeActionMaterials' },
  ]],
  ['drawerAccount', [
    { to: '/profile', icon: 'person_outline_rounded', label: 'profile' },
    { to: '/payments', icon: 'receipt_long_outlined', label: 'paymentsTitle' },
    { to: '/wallet', icon: 'account_balance_wallet_outlined', label: 'wallet' },
  ]],
  ['drawerApp', [
    { to: '/settings', icon: 'tune_rounded', label: 'settingsTitle' },
    { to: '/language', icon: 'translate_rounded', label: 'appLanguage' },
  ]],
];

function MenuContent({ onSignOut }) {
  const { t, fmt, locale } = useApp();
  const { pathname } = useLocation();
  const { theme } = usePrefs();
  const { user, profile } = useSession();
  const { state, snapshot } = useWallet();
  const name = user?.name?.trim() ?? '';
  const about = [classLabel(t, profile?.class_level), streamLabel(t, profile?.stream)].filter(Boolean).join(' · ');
  const balance = state !== 'error' && snapshot ? fmt.integer(snapshot.available) : null;
  return (
    <>
      <div className="drawer-head">
        <Stars size={150} />
        <Link className="drawer-who" to="/profile">
          <span className="initial m-section-title" aria-hidden="true">{[...name][0] ?? '?'}</span>
          <span className="grow"><span className="m-section-title one-line" style={{ display: 'block' }} dir="auto">{name || '—'}</span>{about && <span className="ms-label one-line" style={{ display: 'block' }}>{about}</span>}</span>
        </Link>
        <div className="drawer-money t-label-large">
          <Link to="/packages" aria-label={balance ? t('homeBalanceSemantics', { balance }) : t('walletUnavailable')}><Icon name="monetization_on_outlined" size={16} />{balance ?? '—'}</Link>
          <Link to="/packages">{t('topUpShort')}</Link>
        </div>
      </div>
      <div className="drawer-list">
        {GROUPS.map(([title, items]) => (
          <section key={title}>
            <h2 className="ms-label">{t(title)}</h2>
            {items.map((item) => (
              <Link key={item.to} className="drawer-item" to={item.to} aria-current={(item.on ?? ((path) => at(path, item.to)))(pathname) ? 'page' : undefined}>
                <Icon name={item.icon} size={20} /><span className="grow">{t(item.label)}</span>
                {item.to === '/language' && <span className="ms-label">{t(locale === 'ar' ? 'languageArabic' : 'languageEnglish')}</span>}
              </Link>
            ))}
          </section>
        ))}
        <h2 className="ms-label" style={{ paddingBlock: '12px 8px' }}>{t('drawerAppearance')}</h2>
        <div className="look-control" role="radiogroup" aria-label={t('drawerAppearance')}>
          {[['light', 'light_mode_outlined', 'themeLight'], ['dark', 'dark_mode_outlined', 'themeDark'], ['system', 'brightness_auto_outlined', 'themeSystem']].map(([value, icon, label]) => (
            <button key={value} type="button" role="radio" aria-checked={theme === value} onClick={() => setPref('theme', value)}><Icon name={icon} size={15} /><span className="one-line">{t(label)}</span></button>
          ))}
        </div>
      </div>
      <button type="button" className="drawer-foot t-label-large" onClick={onSignOut}><Icon name="logout_rounded" size={20} />{t('logout')}</button>
    </>
  );
}

/** The side menu: it slides in on a phone, and `pinned` keeps it beside the page. */
export function Drawer({ pinned }) {
  const { t } = useApp();
  const open = useMenu();
  const { pathname } = useLocation();
  const [leaving, setLeaving] = useState(false);
  const from = useRef(pathname);
  useEffect(() => {
    if (from.current !== pathname) setMenu(false);
    from.current = pathname;
  }, [pathname]);
  useEffect(() => () => setMenu(false), []);
  // It slides away before it is gone.
  const [drawn, setDrawn] = useState(open);
  if (open && !drawn) setDrawn(true);
  useEffect(() => {
    if (open || !drawn) return undefined;
    const timer = setTimeout(() => setDrawn(false), 200);
    return () => clearTimeout(timer);
  }, [open, drawn]);
  const close = () => setMenu(false);
  const ask = () => { close(); setLeaving(true); };
  return (
    <>
      {pinned
        ? <nav className="drawer pinned" aria-label={t('drawerLabel')}><MenuContent onSignOut={ask} /></nav>
        : drawn && <Modal label={t('drawerLabel')} className="drawer" scrim={`side ${open ? '' : 'closing'}`} onClose={close}><MenuContent onSignOut={ask} /></Modal>}
      {leaving && <ConfirmDialog title={t('logoutConfirmTitle')} body={t('logoutConfirmBody')} confirm={t('logout')} onConfirm={signOut} onClose={() => setLeaving(false)} />}
    </>
  );
}
