/// Shared limits and isolation policy for pasted HTML activities.
///
/// The host never trusts the document: it is executed with no network, no
/// storage, no top-level navigation and no access to the dashboard document.
/// Everything that enforces that lives here so the player and the tests read
/// the same rules.
export const ACTIVITY_MAX_HTML_BYTES = 5 * 1024 * 1024;

/// The only sandbox token an activity frame gets. No `allow-same-origin` (the
/// document runs in an opaque origin, so it cannot read dashboard cookies,
/// storage or DOM), no `allow-top-navigation`, `allow-popups`, `allow-forms`
/// or `allow-downloads`.
export const ACTIVITY_SANDBOX = 'allow-scripts';

/// Feature policy granted to the frame. Every capability is denied explicitly
/// so a future browser default cannot widen it.
export const ACTIVITY_ALLOW = "geolocation 'none'; camera 'none'; microphone 'none'";

/// Injected as the first element of the document, before any authored markup
/// runs. `default-src 'none'` removes every fetch-capable directive that is not
/// listed, so scripts/styles/fonts/images must be inline or data: and nothing
/// can be loaded from a host.
export const ACTIVITY_CSP = [
  "default-src 'none'",
  "connect-src 'none'",
  "script-src 'unsafe-inline'",
  "style-src 'unsafe-inline'",
  'img-src data: blob:',
  'font-src data:',
  'media-src data: blob:',
  "object-src 'none'",
  "frame-src 'none'",
  "worker-src 'none'",
  "base-uri 'none'",
  "form-action 'none'",
].join('; ');

const CSP_META = `<meta http-equiv="Content-Security-Policy" content="${ACTIVITY_CSP}">`;

/// Byte length of the UTF-8 document, which is what the upload limit counts.
export function activityHtmlBytes(html) {
  return new TextEncoder().encode(html ?? '').length;
}

export function isActivityHtmlTooLarge(html, maxBytes = ACTIVITY_MAX_HTML_BYTES) {
  return activityHtmlBytes(html) > maxBytes;
}

/// Returns the document with the isolation policy injected ahead of any
/// authored content. A `<head>` is used when the author supplied one, otherwise
/// the policy is prepended and the parser opens the implied head for it.
export function prepareActivityHtml(html) {
  const source = typeof html === 'string' ? html : '';
  if (!source.trim()) return { html: '', injected: false };
  const headMatch = /<head\b[^>]*>/i.exec(source);
  if (headMatch) {
    const at = headMatch.index + headMatch[0].length;
    return { html: `${source.slice(0, at)}${CSP_META}${source.slice(at)}`, injected: true };
  }
  return { html: `${CSP_META}${source}`, injected: true };
}

/// A sandboxed frame may still navigate itself: CSP has no shipped directive
/// that blocks a document's own navigation. The host therefore counts loads and
/// treats every load after the first as an escape attempt.
export function isUnexpectedFrameLoad(loadCount) {
  return loadCount > 1;
}

/// The replacement document shown when an activity tried to leave its frame.
/// It carries no script, so it cannot retry.
export const ACTIVITY_BLOCKED_DOCUMENT = `<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="${ACTIVITY_CSP}"></head><body style="font-family:system-ui;margin:24px"><p>This activity tried to open another page and was stopped.</p></body></html>`;
