import { content } from '../content/ar';
import { Button } from './ui/Button';
import { Icon } from './ui/Icon';
import { toArabicDigits } from '../lib/format';

export function FinalCta() {
  const t = content.finalCta;
  const download = content.download;

  return (
    <section className="finalcta" id="download" aria-labelledby="download-title">
      <div className="container">
        <div className="finalcta__card">
          <div className="finalcta__grid">
            <div>
              <h2 className="finalcta__title" id="download-title">
                {t.title}
              </h2>
              <p className="finalcta__sub">{t.subtitle}</p>
              <Button variant="gold" href={download.apkUrl}>
                <Icon name="download" size={19} />
                {t.download}
              </Button>
              <p className="finalcta__note">{t.minAndroidNote}</p>
            </div>

            <div className="finalcta__qr">
              <a className="qr" href={download.apkUrl}>
                <img src={t.qrImage} alt={t.qrAlt} width="140" height="140" />
              </a>
              <span className="qr__label">{t.qrNote}</span>
            </div>
          </div>

          <div className="finalcta__install">
            <p className="install-title">{t.installTitle}</p>
            {t.installSteps.map((step, index) => (
              <div className="install-step" key={step}>
                <span className="install-step__num" aria-hidden="true">
                  {toArabicDigits(index + 1)}
                </span>
                <span>{step}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}
