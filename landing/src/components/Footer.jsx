import { content } from '../content/ar';
import { Icon } from './ui/Icon';

export function Footer() {
  const t = content.footer;
  const { nav, brand } = content;

  return (
    <footer className="site-footer">
      <div className="container">
        <div className="footer__grid">
          <div>
            <span className="logo">
              <span className="logo__mark">
                <img src="/logo.png" alt="" width="38" height="38" />
              </span>
              <span className="logo__text">
                <span className="logo__name">{brand.name}</span>
                <span className="logo__tag">{brand.tagline}</span>
              </span>
            </span>
            <p className="footer__tagline">{t.tagline}</p>
            <p className="footer__about">{t.about}</p>
          </div>

          <div>
            <h2 className="footer__title">{t.linksTitle}</h2>
            <ul className="footer__list">
              {nav.links.map((link) => (
                <li key={link.id}>
                  <a href={`#${link.id}`}>{link.label}</a>
                </li>
              ))}
              <li>
                <a href="#download">{nav.download}</a>
              </li>
            </ul>
          </div>

          <div>
            <h2 className="footer__title">{t.contactTitle}</h2>
            <ul className="footer__list">
              <li>
                <a className="footer__contact" href={t.whatsappUrl} target="_blank" rel="noopener noreferrer">
                  <Icon name="whatsapp" size={16} />
                  <span className="sr-only">{t.whatsappLabel}: </span>
                  <span dir="ltr">{t.whatsapp}</span>
                </a>
              </li>
              <li>
                <a className="footer__contact" href={`mailto:${t.email}`}>
                  <Icon name="mail" size={16} />
                  <span className="sr-only">{t.emailLabel}: </span>
                  <span dir="ltr">{t.email}</span>
                </a>
              </li>
            </ul>
          </div>
        </div>

        <div className="footer__bottom">
          <span>{t.copyright}</span>
          <span className="footer__legal">
            <span>{t.legal}</span>
            <span>{t.privacy}</span>
          </span>
          <span>{t.disclaimer}</span>
        </div>
      </div>
    </footer>
  );
}
