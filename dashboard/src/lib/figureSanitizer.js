/**
 * Browser-side twin of the API figure sanitiser. The server sanitises at import
 * and that stored copy is what arrives here, but the dashboard renders figure
 * bytes with dangerouslySetInnerHTML, so the same allowlist is applied again
 * before anything touches the document. Two gates, one policy.
 */

const HTML_TAGS = [
  'p', 'div', 'span', 'br', 'hr', 'b', 'strong', 'i', 'em', 'u', 's', 'sub', 'sup',
  'small', 'mark', 'blockquote', 'cite', 'ul', 'ol', 'li', 'dl', 'dt', 'dd',
  'table', 'caption', 'colgroup', 'col', 'thead', 'tbody', 'tfoot', 'tr', 'th', 'td',
  'figure', 'figcaption', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'code', 'pre', 'kbd', 'samp', 'var', 'ruby', 'rt', 'rp', 'bdi', 'bdo', 'wbr', 'abbr',
];

const SVG_TAGS = [
  'svg', 'g', 'defs', 'symbol', 'use', 'path', 'rect', 'circle', 'ellipse', 'line',
  'polyline', 'polygon', 'text', 'tspan', 'textpath', 'title', 'desc', 'marker',
  'lineargradient', 'radialgradient', 'stop', 'clippath', 'mask', 'pattern',
];

const COMMON_ATTRS = [
  'class', 'id', 'data-target', 'dir', 'lang', 'role', 'title',
  'aria-label', 'aria-labelledby', 'aria-describedby', 'aria-hidden',
];

const GEOMETRY_ATTRS = [
  'viewbox', 'width', 'height', 'x', 'y', 'x1', 'y1', 'x2', 'y2', 'cx', 'cy', 'r',
  'rx', 'ry', 'd', 'points', 'transform', 'preserveaspectratio', 'gradientunits',
  'gradienttransform', 'offset', 'markerwidth', 'markerheight', 'markerunits',
  'refx', 'refy', 'orient', 'textlength', 'lengthadjust', 'startoffset', 'pathlength',
  'vector-effect', 'clip-path', 'clip-rule', 'fill-rule', 'paint-order', 'shape-rendering',
  'marker-start', 'marker-mid', 'marker-end',
];

const PRESENTATION_ATTRS = [
  'fill', 'fill-opacity', 'stroke', 'stroke-width', 'stroke-opacity', 'stroke-linecap',
  'stroke-linejoin', 'stroke-dasharray', 'stroke-dashoffset', 'stroke-miterlimit',
  'opacity', 'font-size', 'font-family', 'font-weight', 'font-style', 'text-anchor',
  'dominant-baseline', 'letter-spacing', 'line-height', 'text-decoration',
  'stop-color', 'stop-opacity', 'visibility', 'direction', 'style', 'href', 'xlink:href',
];

const ALLOWED_TAGS = new Set([...HTML_TAGS, ...SVG_TAGS]);
const ALLOWED_ATTRS = new Set([...COMMON_ATTRS, ...GEOMETRY_ATTRS, ...PRESENTATION_ATTRS]);

// Removed together with everything inside them: they can execute, fetch or
// reinterpret content. Unlike unknown harmless tags they are never unwrapped.
const DANGEROUS_TAGS = new Set([
  'script', 'style', 'iframe', 'object', 'embed', 'img', 'image', 'foreignobject',
  'form', 'meta', 'link', 'base', 'template', 'math', 'animate', 'animatemotion',
  'animatetransform', 'set', 'discard', 'audio', 'video', 'canvas', 'source',
  'track', 'portal', 'noscript',
]);

const STYLE_PROPS = new Set([
  'fill', 'fill-opacity', 'fill-rule', 'stroke', 'stroke-width', 'stroke-opacity',
  'stroke-linecap', 'stroke-linejoin', 'stroke-dasharray', 'stroke-dashoffset',
  'opacity', 'color', 'font-size', 'font-family', 'font-weight', 'font-style',
  'text-anchor', 'dominant-baseline', 'direction', 'letter-spacing', 'line-height',
  'text-decoration', 'text-align', 'vertical-align', 'white-space', 'stop-color',
  'stop-opacity', 'visibility', 'shape-rendering', 'vector-effect', 'paint-order',
  'background-color', 'border', 'border-collapse', 'border-color', 'border-radius',
  'border-style', 'border-width', 'padding', 'margin', 'width', 'height',
  'max-width', 'max-height', 'display', 'box-sizing', 'accent-color',
]);

const ROLE_VALUES = new Set(['img', 'presentation', 'group', 'figure', 'note', 'math', 'region']);
const DIR_VALUES = new Set(['ltr', 'rtl', 'auto']);
const URL_REFERENCE_ATTRS = new Set(['fill', 'stroke', 'clip-path', 'mask', 'marker-start', 'marker-mid', 'marker-end']);
const URL_REFERENCE = /^url\(\s*#[A-Za-z0-9_.:-]+\s*\)$/;
const HREF_REFERENCE = /^#[A-Za-z0-9_.:-]+$/;
const UNSAFE_VALUE = /(?:javascript|vbscript|data)\s*:|https?\s*:|expression\s*\(|@import|\\/i;
const DANGEROUS_STYLE = /url\s*\(|expression\s*\(|@import|javascript\s*:|vbscript\s*:|data\s*:|\/\*|!important/i;

function sanitizeStyle(value) {
  const kept = [];
  for (const declaration of String(value).split(';')) {
    const colon = declaration.indexOf(':');
    if (colon <= 0) continue;
    const prop = declaration.slice(0, colon).trim().toLowerCase();
    const raw = declaration.slice(colon + 1).trim();
    if (!STYLE_PROPS.has(prop) || !raw || DANGEROUS_STYLE.test(raw)) continue;
    kept.push(`${prop}: ${raw}`);
  }
  return kept.join('; ');
}

function unsafeValue(name, value) {
  const text = String(value ?? '');
  if (!text) return false;
  if (/[<>]/.test(text)) return true;
  if (UNSAFE_VALUE.test(text)) return true;
  if (name === 'href' || name === 'xlink:href') return !HREF_REFERENCE.test(text);
  if (URL_REFERENCE_ATTRS.has(name)) return text.toLowerCase().includes('url(') && !URL_REFERENCE.test(text);
  return false;
}

function cleanAttributes(element, removed) {
  for (const attribute of [...element.attributes]) {
    const name = attribute.name.toLowerCase();
    if (!ALLOWED_ATTRS.has(name)) {
      element.removeAttribute(attribute.name);
      removed.attributes.add(name);
      continue;
    }
    if (name === 'style') {
      const cleaned = sanitizeStyle(attribute.value);
      if (cleaned) element.setAttribute(attribute.name, cleaned);
      else {
        element.removeAttribute(attribute.name);
        removed.styles.add('style');
      }
      continue;
    }
    if (name === 'dir' && !DIR_VALUES.has(attribute.value.toLowerCase())) {
      element.removeAttribute(attribute.name);
      removed.attributes.add(name);
      continue;
    }
    if (name === 'direction' && !['ltr', 'rtl'].includes(attribute.value.toLowerCase())) {
      element.removeAttribute(attribute.name);
      removed.attributes.add(name);
      continue;
    }
    if (name === 'role' && !ROLE_VALUES.has(attribute.value.toLowerCase())) {
      element.removeAttribute(attribute.name);
      removed.attributes.add(name);
      continue;
    }
    if (unsafeValue(name, attribute.value)) {
      element.removeAttribute(attribute.name);
      removed.attributes.add(name);
    }
  }
}

function emptyReport() {
  return { tags: new Set(), attributes: new Set(), styles: new Set() };
}

function reportSummary(removed) {
  return {
    tags: [...removed.tags],
    attributes: [...removed.attributes],
    styles: [...removed.styles],
  };
}

/**
 * Sanitises one static figure. Returns `{ ok: true, html, removed }` or
 * `{ ok: false, reason }`. Interactive documents are returned verbatim: they
 * are isolated by the sandbox frame, not by the inline markup filter.
 */
export function sanitizeFigureContent({ content, format } = {}) {
  const raw = String(content ?? '');
  if (!raw.trim()) return { ok: false, reason: 'empty' };
  if (format === 'interactive') return { ok: true, html: raw, removed: { tags: [], attributes: [], styles: [] } };

  const parser = new DOMParser();
  const doc = parser.parseFromString(`<body>${raw}</body>`, 'text/html');
  const container = doc.body;
  const removed = emptyReport();

  for (const element of [...container.querySelectorAll('*')]) {
    const tag = element.tagName.toLowerCase();
    if (DANGEROUS_TAGS.has(tag)) {
      removed.tags.add(tag);
      element.remove();
      continue;
    }
    if (!ALLOWED_TAGS.has(tag)) {
      // Harmless unknown wrapper: keep the words, drop the element.
      removed.tags.add(tag);
      element.replaceWith(...element.childNodes);
      continue;
    }
    cleanAttributes(element, removed);
  }

  const svgs = [...container.querySelectorAll('svg')];
  if (!svgs.length) return { ok: false, reason: 'no_svg' };
  for (const svg of svgs) {
    const viewBox = svg.getAttribute('viewBox') ?? svg.getAttribute('viewbox');
    if (!viewBox || !viewBox.trim()) return { ok: false, reason: 'no_viewbox' };
  }
  if (format === 'svg') {
    const roots = [...container.children];
    if (roots.length !== 1 || roots[0].tagName.toLowerCase() !== 'svg') {
      return { ok: false, reason: 'not_svg' };
    }
  }

  return { ok: true, html: container.innerHTML, removed: reportSummary(removed) };
}
