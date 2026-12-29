import { content } from '../content/ar';

const phone = content.hero.phone;

export function PhoneMockup({ children }) {
  return (
    <div className="phone">
      <div className="phone__frame">
        <span className="phone__notch" aria-hidden="true" />
        <div className="phone__screen">
          <img
            className="phone__shot phone__shot--light"
            src={phone.light.src}
            alt={phone.light.alt}
            width="360"
            height="800"
            fetchpriority="high"
            decoding="async"
          />
          <img
            className="phone__shot phone__shot--dark"
            src={phone.dark.src}
            alt={phone.dark.alt}
            width="360"
            height="800"
            loading="lazy"
            decoding="async"
          />
        </div>
      </div>
      {children}
    </div>
  );
}
