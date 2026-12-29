import { useState } from 'react';
import { appInfo, env } from '../../core/env.js';
import { useApp } from '../../core/l10n.js';
import { playSound } from '../../core/sound.js';
import { MAX_TEXT_SCALE, MIN_TEXT_SCALE, clearUserPrefs, setPref, usePrefs } from '../../core/prefs.js';
import { storage } from '../../core/storage.js';
import { useOnline } from '../../ui/useOnline.js';
import { AppMark, Button, Card, ConfirmDialog, CopyField, Icon, IconButton, Page, SectionHeader, Segmented, Switch, Tile, snack } from '../../ui/index.jsx';
import { signOut, useSession } from '../auth/session.js';
import { waitingAnswers } from '../practice/practice.js';
import { classLabel, streamLabel } from './labels.js';

const Section = ({ title, children }) => <section><SectionHeader title={title} />{children}</section>;
const Lines = ({ children }) => <Card pad={false}>{children.flatMap((child, index) => (index ? [<hr key={`line-${index}`} className="divider" />, child] : [child]))}</Card>;

export function ProfileScreen() {
  const { t } = useApp();
  const { user, profile } = useSession();
  const [leaving, setLeaving] = useState(false);
  const name = user?.name?.trim() ?? '';
  const pills = [classLabel(t, profile?.class_level), streamLabel(t, profile?.stream)].filter(Boolean);
  return (
    <Page title={t('profileTitle')} back="/home">
      <div className="stack stretch gap-lg">
        <Card className="primary row" style={{ gap: 'var(--space-md)' }}>
          <span className="t-title-large avatar" aria-hidden="true">{[...name][0] ?? '?'}</span>
          <div className="grow">
            <p className="t-title-medium" dir="auto">{name}</p>
            {[user?.email, user?.phone].filter(Boolean).map((line) => <p key={line} className="t-body-small"><bdi dir="ltr">{line}</bdi></p>)}
            {pills.length > 0 && <div className="row wrap" style={{ paddingBlockStart: 'var(--space-xs)' }}>{pills.map((pill) => <span key={pill} className="badge on-primary t-label-small">{pill}</span>)}</div>}
          </div>
        </Card>
        <Section title={t('settingsTitle')}>
          <Lines>{[
            <Tile key="settings" icon="tune_rounded" title={t('settingsTitle')} to="/settings" />,
            <Tile key="payments" icon="receipt_long_outlined" title={t('paymentsTitle')} to="/payments" />,
          ]}</Lines>
        </Section>
        <Section title={t('groupHelp')}>
          <Lines>{[
            <Tile key="support" icon="support_agent_rounded" title={t('contactSupport')} to="/support" />,
            <Tile key="diagnostics" icon="bug_report_outlined" title={t('diagnosticsTitle')} to="/diagnostics" />,
            <Tile key="delete" icon="person_off_outlined" title={t('deleteAccount')} subtitle={t('deleteAccountHint')} to="/support" />,
          ]}</Lines>
        </Section>
        <Section title={t('aboutAndLegal')}>
          <Lines>{[
            <Tile key="about" icon="info_outline_rounded" title={t('aboutApp')} to="/about" />,
            <Tile key="terms" icon="description_outlined" title={t('terms')} to="/terms" />,
            <Tile key="privacy" icon="lock_outline_rounded" title={t('privacy')} to="/privacy" />,
          ]}</Lines>
        </Section>
        <Card pad={false}><Tile icon="logout_rounded" title={t('logout')} danger chevron={false} onClick={() => setLeaving(true)} /></Card>
        <p className="t-label-small muted center">{t('version', { value: env.appVersion })}</p>
      </div>
      {leaving && <ConfirmDialog title={t('logoutConfirmTitle')} body={t('logoutConfirmBody')} confirm={t('logout')} onConfirm={signOut} onClose={() => setLeaving(false)} />}
    </Page>
  );
}

export function SettingsScreen() {
  const { t, fmt } = useApp();
  const { locale, theme, textScale, digits, sound } = usePrefs();
  const { user } = useSession();
  const [clearing, setClearing] = useState(false);
  function clearSaved() {
    storage.removePrefix(`cache.${user?.id}.`);
    storage.removePrefix(`activity.${user?.id ?? 'guest'}.`);
    clearUserPrefs();
    setClearing(false);
    snack(t('cacheCleared'));
  }
  return (
    <Page title={t('settingsTitle')} back="/profile">
      <div className="stack stretch gap-lg">
        <Section title={t('appearance')}>
          <Card className="stack stretch gap-sm">
            <Segmented wide label={t('appearance')} value={theme} onChange={(value) => setPref('theme', value)} options={[
              { value: 'system', icon: 'brightness_auto_outlined', label: t('themeSystem') },
              { value: 'light', icon: 'light_mode_outlined', label: t('themeLight') },
              { value: 'dark', icon: 'dark_mode_outlined', label: t('themeDark') },
            ]} />
            <div className="row theme-sample">
              <span className="swatch"><Icon name="menu_book_rounded" size={20} /></span>
              <div className="grow"><p className="t-title-small">{t('appName')}</p><p className="t-body-small muted">{t('tagline')}</p></div>
            </div>
            <p className="t-body-small muted">{t('appearanceHint')}</p>
          </Card>
        </Section>
        <Section title={t('groupSound')}>
          <Card><Switch icon="graphic_eq_rounded" checked={sound} label={t('soundEffects')} hint={t('soundEffectsHint')} onChange={(on) => { setPref('sound', on); if (on) playSound('sent'); }} /></Card>
        </Section>
        <Section title={t('groupReading')}>
          <Card className="stack stretch gap-sm">
            <div className="row"><label htmlFor="text-size" className="t-title-small grow">{t('textSize')}</label><span className="t-label-large">{fmt.textScale(textScale)}</span></div>
            <p className="t-body-large" style={{ lineHeight: 1.8 }}>{t('readingSample')}</p>
            <input id="text-size" className="slider" type="range" min={MIN_TEXT_SCALE} max={MAX_TEXT_SCALE} step={0.05} value={textScale}
              aria-valuetext={fmt.textScale(textScale)} onChange={(event) => setPref('textScale', event.target.value)} />
          </Card>
        </Section>
        <Section title={t('groupLanguageNumbers')}>
          <Card className="stack stretch gap-xs">
            <p className="t-title-small">{t('appLanguage')}</p>
            <Segmented wide label={t('appLanguage')} value={locale} onChange={(value) => setPref('locale', value)}
              options={[{ value: 'ar', label: t('languageArabic') }, { value: 'en', label: t('languageEnglish') }]} />
            <p className="t-body-small muted">{t('appLanguageHint')}</p>
            <hr className="divider" style={{ marginBlock: 'var(--space-sm)' }} />
            <p className="t-title-small">{t('digitStyle')}</p>
            <Segmented wide label={t('digitStyle')} value={digits} onChange={(value) => setPref('digits', value)}
              options={[{ value: 'arabic', label: t('digitsArabic') }, { value: 'western', label: t('digitsWestern') }]} />
            <p className="t-body-small muted">{t('digitStyleHint')}</p>
          </Card>
        </Section>
        <Section title={t('groupData')}>
          <Card pad={false}><Tile icon="delete_sweep_outlined" title={t('clearCache')} subtitle={t('clearCacheIncludesQueue')} chevron={false} onClick={() => setClearing(true)} /></Card>
        </Section>
        <Section title={t('groupHelp')}>
          <Lines>{[
            <Tile key="support" icon="support_agent_rounded" title={t('contactSupport')} to="/support" />,
            <Tile key="diagnostics" icon="bug_report_outlined" title={t('diagnosticsTitle')} to="/diagnostics" />,
          ]}</Lines>
        </Section>
      </div>
      {clearing && (
        <ConfirmDialog title={t('clearCacheConfirmTitle')} body={t('clearCacheConfirmBody')} confirm={t('clearCache')} onConfirm={clearSaved} onClose={() => setClearing(false)}>
          <p className="t-body-small error-text">{t('clearCacheIncludesQueue')}</p>
        </ConfirmDialog>
      )}
    </Page>
  );
}

export function SupportScreen() {
  const { t } = useApp();
  const { user } = useSession();
  return (
    <Page title={t('support')} back="/profile">
      <div className="stack stretch gap-lg">
        <div className="stack gap-xs"><h2 className="t-title-medium">{t('paymentHelp')}</h2><p className="t-body-medium muted">{t('paymentHelpBody')}</p></div>
        {user?.email && <Section title={t('accountDetails')}><CopyField label={t('email')} value={user.email} mono /></Section>}
        <Section title={t('supportPhoneLabel')}>
          <div className="stack stretch gap-sm">
            <CopyField label={t('supportPhoneLabel')} value={appInfo.supportPhone} mono />
            <Button icon="call_outlined" onClick={() => window.location.assign(`tel:${appInfo.supportPhone}`)}>{t('callSupport')}</Button>
          </div>
        </Section>
        <Section title={t('supportWhatsAppLabel')}>
          <div className="stack stretch gap-sm">
            <CopyField label={t('supportWhatsAppLabel')} value={appInfo.supportWhatsApp} mono />
            <Button variant="outlined" icon="chat_outlined" onClick={() => window.open(`https://wa.me/${appInfo.supportWhatsApp}`, '_blank', 'noopener')}>{t('openWhatsApp')}</Button>
          </div>
        </Section>
        <p className="t-body-small" style={{ padding: 'var(--space-md)', borderRadius: 'var(--radius-card)', background: 'var(--surface-container-highest)' }}>{t('deleteAccountHint')}</p>
      </div>
    </Page>
  );
}

export function AboutScreen() {
  const { t } = useApp();
  return (
    <Page title={t('aboutApp')} back="/profile">
      <div className="stack stretch gap-lg">
        <div className="stack center" style={{ alignItems: 'center', paddingBlockStart: 'var(--space-md)' }}>
          <AppMark size={88} />
          <h2 className="t-headline-small" style={{ paddingBlock: 'var(--space-md) var(--space-xxs)' }}>{t('appName')}</h2>
          <p className="t-body-medium muted">{t('tagline')}</p>
        </div>
        <p className="t-body-large">{t('aboutBody')}</p>
        <p className="t-label-medium muted center">{t('version', { value: env.appVersion })}</p>
        <Lines>{[
          <Tile key="terms" icon="description_outlined" title={t('terms')} to="/terms" />,
          <Tile key="privacy" icon="lock_outline_rounded" title={t('privacy')} to="/privacy" />,
          <Tile key="support" icon="support_agent_rounded" title={t('contactSupport')} to="/support" />,
        ]}</Lines>
      </div>
    </Page>
  );
}

export function DiagnosticsScreen() {
  const { t, fmt } = useApp();
  const online = useOnline();
  const [checkedAt, setCheckedAt] = useState(() => new Date());
  const rows = [
    { label: t('serverUrl'), value: new URL(env.apiBase, window.location.origin).href, hint: t('diagnosticsApiHint') },
    { label: t('appVersionLabel'), value: env.appVersion },
    { label: t('apiMode'), value: t(env.fakeApi ? 'fakeApi' : 'liveApi') },
    { label: t('connectionLabel'), value: t(online ? 'online' : 'offline'), hint: t('diagnosticsConnectionHint') },
    { label: t('pendingAnswers'), value: fmt.integer(waitingAnswers().length), hint: t('diagnosticsPendingHint') },
  ];
  return (
    <Page title={t('diagnosticsTitle')} back="/profile" actions={<IconButton icon="refresh_rounded" label={t('retry')} onClick={() => setCheckedAt(new Date())} />}>
      <div className="stack stretch gap-md">
        <p className="t-body-small muted">{t('diagnosticsIntro')}</p>
        <Lines>{rows.map((row) => (
          <dl key={row.label} className="fact">
            <dt className="t-body-small muted">{row.label}</dt>
            <dd><span className="t-body-medium" dir="auto">{row.value}</span>{row.hint && <span className="t-label-small muted">{row.hint}</span>}</dd>
          </dl>
        ))}</Lines>
        <p className="t-label-small muted">{t('lastChecked', { time: fmt.time(checkedAt) })}</p>
      </div>
    </Page>
  );
}
