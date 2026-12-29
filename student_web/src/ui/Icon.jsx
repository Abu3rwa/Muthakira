import { icons } from './icons.generated.js';

/** The icons Flutter flips in Arabic because they point along the text. */
const POINTS_FORWARD = /^(arrow_back|arrow_forward|chevron_left|chevron_right|help_outline|open_in_new|undo|toc|receipt_long|logout)_/;

export function Icon({ name, size = 24, className = '', title }) {
  return (
    <svg
      className={`icon ${POINTS_FORWARD.test(name) ? 'mirror' : ''} ${className}`}
      width={size} height={size} viewBox="0 0 24 24"
      role={title ? 'img' : undefined} aria-label={title} aria-hidden={title ? undefined : true}
      dangerouslySetInnerHTML={{ __html: icons[name] ?? '' }}
    />
  );
}

/** Points where the reader is heading, in either language. */
export const Chevron = ({ size = 20 }) => <Icon name="chevron_right_rounded" size={size} />;
