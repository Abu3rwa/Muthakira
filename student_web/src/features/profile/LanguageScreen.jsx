import { useApp } from '../../core/l10n.js';
import { setPref } from '../../core/prefs.js';
import { Icon } from '../../ui/index.jsx';
import { LibraryPage } from '../../ui/manuscript.jsx';

export function LanguageScreen() {
  const { t, locale } = useApp();
  return (
    <LibraryPage back title={t('appLanguage')}>
      <div className="stack stretch gap-sm" role="radiogroup" aria-label={t('appLanguage')} style={{ paddingInline: 4 }}>
        <p className="m-meta" style={{ paddingBlock: '4px' }}>{t('appLanguageHint')}</p>
        {[['ar', t('languageArabic')], ['en', t('languageEnglish')]].map(([value, label]) => (
          <button key={value} type="button" className="language-option t-body-large" role="radio" aria-checked={locale === value} onClick={() => setPref('locale', value)}>
            <Icon name={locale === value ? 'check_circle_rounded' : 'circle_outlined'} size={20} />{label}
          </button>
        ))}
      </div>
    </LibraryPage>
  );
}
