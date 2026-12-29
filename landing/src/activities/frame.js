export const MAX_ACTIVITY_BYTES = 5 * 1024 * 1024;
export const FRAME_SANDBOX = 'allow-scripts';
export const FRAME_CSP = [
  "default-src 'none'",
  "script-src 'unsafe-inline'",
  "style-src 'unsafe-inline'",
  "img-src data: blob:",
  "font-src data:",
  "media-src data: blob:",
  "connect-src 'none'",
  "frame-src 'none'",
  "object-src 'none'",
  "worker-src 'none'",
  "base-uri 'none'",
  "form-action 'none'",
].join('; ');

export function isPlayerMessage(event, source, nonce) {
  const data = event.data;
  return Boolean(source && event.source === source && data && typeof data === 'object'
    && data.channel === 'bakir-web-activity' && data.nonce === nonce
    && (data.type === 'ready' || data.type === 'complete')
    && Object.keys(data).length === 3);
}

export function preparePlayerHtml(html, nonce, language = 'ar', documentObject = document) {
  if (typeof html !== 'string' || !html.trim() || new TextEncoder().encode(html).length > MAX_ACTIVITY_BYTES) {
    throw new Error('Invalid activity document');
  }
  if (!/^[a-f0-9-]{36}$/.test(nonce)) throw new Error('Invalid frame nonce');
  // A template parses without running scripts or fetching authored resources in the parent page.
  const template = documentObject.createElement('template');
  template.innerHTML = html;
  template.content.querySelectorAll('base, meta[http-equiv], iframe, frame, frameset, object, embed, link, script[src]').forEach((node) => node.remove());
  const bridge = `(() => {
    let finished = false;
    let ready = false;
    const emit = (type) => parent.postMessage({ channel: 'bakir-web-activity', nonce: ${JSON.stringify(nonce)}, type }, '*');
    window.addEventListener('message', (event) => {
      if (event.source === parent && event.data?.channel === 'bakir-web-host-ready' && event.data?.nonce === ${JSON.stringify(nonce)}) {
        if (finished) emit('complete');
        else if (ready) emit('ready');
      }
    });
    const send = (raw) => {
      if (finished || typeof raw !== 'string' || raw.length > 16384) return;
      let data;
      try { data = JSON.parse(raw); } catch { return; }
      if (!data || (data.type !== 'ready' && data.type !== 'complete')) return;
      if (data.type === 'ready') {
        if (ready) return;
        ready = true;
      }
      if (data.type === 'complete') finished = true;
      emit(data.type);
      if (finished) document.documentElement.inert = true;
    };
    // Activities authored for the app do not always announce readiness. Treat a
    // completed document load (plus a fallback) as ready so no published activity
    // can sit behind the host's loading overlay.
    const autoReady = () => { if (!ready && !finished) { ready = true; emit('ready'); } };
    if (document.readyState === 'complete') setTimeout(autoReady, 200);
    else window.addEventListener('load', () => setTimeout(autoReady, 200));
    setTimeout(autoReady, 4000);
    Object.defineProperty(window, 'BakirNative', { value: Object.freeze({ postMessage: send }), writable: false, configurable: false });
  })();`;
  const lang = language === 'en' ? 'en' : 'ar';
  return `<!doctype html><html lang="${lang}" dir="${lang === 'en' ? 'ltr' : 'rtl'}"><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="${FRAME_CSP}"><meta name="referrer" content="no-referrer"><meta name="viewport" content="width=device-width,initial-scale=1"><script>${bridge}</script></head><body>${template.innerHTML}</body></html>`;
}
