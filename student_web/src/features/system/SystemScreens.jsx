import { useEffect, useState } from 'react';
import { appInfo } from '../../core/env.js';
import { useApp } from '../../core/l10n.js';
import { AppMark, Button, CopyField, Icon, Page, Spinner, usePageTitle } from '../../ui/index.jsx';
import { useOnline } from '../../ui/useOnline.js';
import { signOut } from '../auth/session.js';

export function SplashScreen() {
  const { t } = useApp();
  const [slow, setSlow] = useState(false);
  useEffect(() => {
    const timer = setTimeout(() => setSlow(true), 6000);
    return () => clearTimeout(timer);
  }, []);
  return (
    <main className="message-page">
      <div className="stack center gap-xs" style={{ alignItems: 'center' }}>
        <AppMark size={88} />
        <h1 className="t-headline-medium" style={{ paddingBlockStart: 'var(--space-xs)' }}>{t('appName')}</h1>
        <p className="t-body-medium muted">{t('tagline')}</p>
        <div style={{ paddingBlockStart: 'var(--space-lg)' }}><Spinner large label={t('loading')} /></div>
        {slow && <p className="t-body-small muted" style={{ paddingBlockStart: 'var(--space-md)' }}>{t('splashBusyHint')}</p>}
      </div>
    </main>
  );
}

function MessageScreen({ icon, title, body, tone = 'var(--primary)', children }) {
  usePageTitle(title);
  return (
    <main id="content" className="message-page">
      <div className="stack stretch gap-xs center">
        <span style={{ color: tone, display: 'grid', placeItems: 'center', paddingBlockEnd: 'var(--space-xs)' }}><Icon name={icon} size={64} /></span>
        <h1 className="t-title-large">{title}</h1>
        <p className="t-body-medium muted">{body}</p>
        {children && <div className="stack stretch gap-sm" style={{ paddingBlockStart: 'var(--space-md)' }}>{children}</div>}
      </div>
    </main>
  );
}

export function NotFoundScreen() {
  const { t } = useApp();
  return <MessageScreen icon="explore_off_outlined" title={t('notFoundTitle')} body={t('notFoundBody')}><Button to="/">{t('goHome')}</Button></MessageScreen>;
}

export function MaintenanceScreen() {
  const { t } = useApp();
  return <MessageScreen icon="construction_rounded" title={t('maintenanceTitle')} body={t('maintenanceBody')}><Button onClick={() => window.location.assign(import.meta.env.BASE_URL)}>{t('retry')}</Button></MessageScreen>;
}

export function BlockedScreen() {
  const { t } = useApp();
  return (
    <MessageScreen icon="block_rounded" tone="var(--error)" title={t('blockedTitle')} body={t('blockedBody')}>
      <CopyField label={t('support')} value={appInfo.supportPhone} />
      <Button icon="chat_bubble_outline_filled" onClick={() => window.open(`https://wa.me/${appInfo.supportWhatsApp}`, '_blank', 'noopener')}>{t('contactSupport')}</Button>
      <Button variant="text" wide onClick={signOut}>{t('logout')}</Button>
    </MessageScreen>
  );
}

function LegalScreen({ title, body }) {
  const { t, rtl } = useApp();
  return (
    <main id="content">
      <Page title={t(title)} back>
        <div className="stack gap-lg" style={{ maxWidth: 640 }}>
          <p className={rtl ? 'reading' : ''} style={{ fontSize: 'calc(var(--reading-size-long) * var(--text-scale))', lineHeight: 'var(--reading-line-height)', whiteSpace: 'pre-line' }}>{t(body)}</p>
          <p className="t-body-small muted" dir="ltr" style={{ textAlign: 'start' }}>{appInfo.privacyUrl}</p>
        </div>
      </Page>
    </main>
  );
}
export const TermsScreen = () => <LegalScreen title="termsTitle" body="termsBody" />;
export const PrivacyScreen = () => <LegalScreen title="privacyTitle" body="privacyBody" />;


/** A part of the app could not be fetched, or something went wrong while drawing it. */
export function BrokenScreen() {
  const { t } = useApp();
  const online = useOnline();
  return (
    <MessageScreen icon={online ? 'error_outline_filled' : 'wifi_off_outlined'} title={t('errorTitle')} body={t(online ? 'errorUnknown' : 'errorNetworkError')}>
      <Button icon="refresh_filled" onClick={() => window.location.reload()}>{t('retry')}</Button>
    </MessageScreen>
  );
}
