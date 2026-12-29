import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Button } from './ui/Button';
import { Badge } from './ui/Badge';
import { Icon } from './ui/Icon';
import { formatSdg, toArabicDigits } from '../lib/format';

const rateOf = (pkg) => pkg.price / pkg.credits;

export function Pricing() {
  const t = content.pricing;
  const download = content.download;
  const baseRate = Math.max(...t.packages.map(rateOf));

  return (
    <section className="section" id="pricing" aria-labelledby="pricing-title">
      <div className="container">
        <SectionHeading id="pricing-title" title={t.title} subtitle={t.subtitle} />

        <Reveal className="plans">
          {t.packages.map((pkg) => {
            const rate = rateOf(pkg);
            const saving = Math.round((1 - rate / baseRate) * 100);
            const nameId = `plan-${pkg.id}`;
            return (
              <article
                className={`card plan ${pkg.featured ? 'plan--featured' : ''}`.trim()}
                key={pkg.id}
                aria-labelledby={nameId}
              >
                {pkg.featured ? <span className="plan__flag">{pkg.note}</span> : null}
                <header className="plan__head">
                  <h3 className="plan__name" id={nameId}>
                    {pkg.name}
                  </h3>
                  <p className="plan__tagline">{pkg.tagline}</p>
                </header>
                <p className="plan__credits">
                  <strong>{toArabicDigits(pkg.credits)}</strong>
                  <span>{t.creditsLabel}</span>
                </p>
                <p className="plan__example">
                  <Badge variant="example">{t.exampleLabel}</Badge>
                  <span>{t.exampleTemplate.replace('{n}', toArabicDigits(Math.floor(pkg.credits / 2)))}</span>
                </p>
                <div className="plan__price-block">
                  <p className="plan__price">{formatSdg(pkg.price)}</p>
                  <p className="plan__meta">
                    <span>{t.perCreditTemplate.replace('{n}', toArabicDigits(Math.round(rate)))}</span>
                    {saving >= 5 ? (
                      <span className="plan__saving">
                        {t.savingTemplate.replace('{n}', toArabicDigits(saving))}
                      </span>
                    ) : null}
                  </p>
                </div>
                <Button
                  variant={pkg.featured ? 'primary' : 'ghost'}
                  href={download.apkUrl}
                  className="plan__cta"
                >
                  {t.choose}
                </Button>
              </article>
            );
          })}
        </Reveal>

        <Reveal>
          <div className="card bankak" aria-labelledby="bankak-title">
            <div className="bankak__intro">
              <span className="icon-tile">
                <Icon name="wallet" size={22} />
              </span>
              <div>
                <h3 className="bankak__title" id="bankak-title">
                  {t.bankakTitle}
                </h3>
                <p className="bankak__note">
                  <Icon name="shield" size={15} />
                  <span>{t.bankakNote}</span>
                </p>
              </div>
            </div>
            <ol className="bankak__steps">
              {t.bankakSteps.map((step, index) => (
                <li className="bankak__step" key={step}>
                  <span className="bankak__num" aria-hidden="true">
                    {toArabicDigits(index + 1)}
                  </span>
                  <span>{step}</span>
                </li>
              ))}
            </ol>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
