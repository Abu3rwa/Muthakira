/// Device-side twin of the API figure sanitiser.
///
/// The server sanitises at import, but a lesson, a paper or an older cached
/// copy can predate a policy change, so the same allowlist runs again before
/// any markup reaches a drawing or a WebView. Two gates, one policy.
library;

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

const Set<String> _htmlTags = <String>{
  'p', 'div', 'span', 'br', 'hr', 'b', 'strong', 'i', 'em', 'u', 's', 'sub',
  'sup', 'small', 'mark', 'blockquote', 'cite', 'ul', 'ol', 'li', 'dl', 'dt',
  'dd', 'table', 'caption', 'colgroup', 'col', 'thead', 'tbody', 'tfoot', 'tr',
  'th', 'td', 'figure', 'figcaption', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'code', 'pre', 'kbd', 'samp', 'var', 'ruby', 'rt', 'rp', 'bdi', 'bdo', 'wbr',
  'abbr',
};

const Set<String> _svgTags = <String>{
  'svg', 'g', 'defs', 'symbol', 'use', 'path', 'rect', 'circle', 'ellipse',
  'line', 'polyline', 'polygon', 'text', 'tspan', 'textpath', 'title', 'desc',
  'marker', 'lineargradient', 'radialgradient', 'stop', 'clippath', 'mask',
  'pattern',
};

const Set<String> _commonAttrs = <String>{
  'class', 'id', 'data-target', 'dir', 'lang', 'role', 'title', 'aria-label',
  'aria-labelledby', 'aria-describedby', 'aria-hidden',
};

const Set<String> _geometryAttrs = <String>{
  'viewbox', 'width', 'height', 'x', 'y', 'x1', 'y1', 'x2', 'y2', 'cx', 'cy',
  'r', 'rx', 'ry', 'd', 'points', 'transform', 'preserveaspectratio',
  'gradientunits', 'gradienttransform', 'offset', 'markerwidth', 'markerheight',
  'markerunits', 'refx', 'refy', 'orient', 'textlength', 'lengthadjust',
  'startoffset', 'pathlength', 'vector-effect', 'clip-path', 'clip-rule',
  'fill-rule', 'paint-order', 'shape-rendering', 'marker-start', 'marker-mid',
  'marker-end',
};

const Set<String> _presentationAttrs = <String>{
  'fill', 'fill-opacity', 'stroke', 'stroke-width', 'stroke-opacity',
  'stroke-linecap', 'stroke-linejoin', 'stroke-dasharray', 'stroke-dashoffset',
  'stroke-miterlimit', 'opacity', 'font-size', 'font-family', 'font-weight',
  'font-style', 'text-anchor', 'dominant-baseline', 'letter-spacing',
  'line-height', 'text-decoration', 'stop-color', 'stop-opacity', 'visibility',
  'direction', 'style', 'href', 'xlink:href',
};

final Set<String> _allowedTags = <String>{
  ..._htmlTags,
  ..._svgTags,
};

final Set<String> _allowedAttrs = <String>{
  ..._commonAttrs,
  ..._geometryAttrs,
  ..._presentationAttrs,
};

/// Removed with everything inside: they execute, fetch or reinterpret content.
const Set<String> _dangerousTags = <String>{
  'script', 'style', 'iframe', 'object', 'embed', 'img', 'image',
  'foreignobject', 'form', 'meta', 'link', 'base', 'template', 'math',
  'animate', 'animatemotion', 'animatetransform', 'set', 'discard', 'audio',
  'video', 'canvas', 'source', 'track', 'portal', 'noscript',
};

const Set<String> _styleProps = <String>{
  'fill', 'fill-opacity', 'fill-rule', 'stroke', 'stroke-width',
  'stroke-opacity', 'stroke-linecap', 'stroke-linejoin', 'stroke-dasharray',
  'stroke-dashoffset', 'opacity', 'color', 'font-size', 'font-family',
  'font-weight', 'font-style', 'text-anchor', 'dominant-baseline', 'direction',
  'letter-spacing', 'line-height', 'text-decoration', 'text-align',
  'vertical-align', 'white-space', 'stop-color', 'stop-opacity', 'visibility',
  'shape-rendering', 'vector-effect', 'paint-order', 'background-color',
  'border', 'border-collapse', 'border-color', 'border-radius', 'border-style',
  'border-width', 'padding', 'margin', 'width', 'height', 'max-width',
  'max-height', 'display', 'box-sizing', 'accent-color',
};

const Set<String> _roleValues = <String>{
  'img', 'presentation', 'group', 'figure', 'note', 'math', 'region',
};
const Set<String> _dirValues = <String>{'ltr', 'rtl', 'auto'};
const Set<String> _urlReferenceAttrs = <String>{
  'fill', 'stroke', 'clip-path', 'mask', 'marker-start', 'marker-mid',
  'marker-end',
};

final RegExp _urlReference = RegExp(r'^url\(\s*#[A-Za-z0-9_.:\-]+\s*\)$');
final RegExp _hrefReference = RegExp(r'^#[A-Za-z0-9_.:\-]+$');
final RegExp _unsafeValuePattern = RegExp(
  r'(?:javascript|vbscript|data)\s*:|https?\s*:|expression\s*\(|@import|\\',
  caseSensitive: false,
);
final RegExp _dangerousStyle = RegExp(
  r'url\s*\(|expression\s*\(|@import|javascript\s*:|vbscript\s*:|data\s*:|/\*|!important',
  caseSensitive: false,
);

/// `{ok: true, html, removed}` or `{ok: false, reason}`. Interactive documents
/// pass through verbatim: the sandboxed WebView isolates them, not this filter.
class FigureSanitizeResult {
  const FigureSanitizeResult._({
    required this.ok,
    this.html = '',
    this.reason,
    this.removedTags = const <String>{},
    this.removedAttributes = const <String>{},
    this.removedStyles = const <String>{},
  });

  factory FigureSanitizeResult.reject(String reason) =>
      FigureSanitizeResult._(ok: false, reason: reason);

  final bool ok;
  final String html;
  final String? reason;
  final Set<String> removedTags;
  final Set<String> removedAttributes;
  final Set<String> removedStyles;
}

String _nameOf(Object key) => key is dom.AttributeName
    ? key.toString().toLowerCase()
    : key.toString().toLowerCase();

String _cleanStyle(String value) {
  final List<String> kept = <String>[];
  for (final String declaration in value.split(';')) {
    final int colon = declaration.indexOf(':');
    if (colon <= 0) continue;
    final String prop = declaration.substring(0, colon).trim().toLowerCase();
    final String raw = declaration.substring(colon + 1).trim();
    if (!_styleProps.contains(prop) || raw.isEmpty) continue;
    if (_dangerousStyle.hasMatch(raw)) continue;
    kept.add('$prop: $raw');
  }
  return kept.join('; ');
}

bool _unsafeValue(String name, String value) {
  if (value.isEmpty) return false;
  if (value.contains('<') || value.contains('>')) return true;
  if (_unsafeValuePattern.hasMatch(value)) return true;
  if (name == 'href' || name == 'xlink:href') {
    return !_hrefReference.hasMatch(value);
  }
  if (_urlReferenceAttrs.contains(name)) {
    final String lower = value.toLowerCase();
    return lower.contains('url(') && !_urlReference.hasMatch(value);
  }
  return false;
}

void _cleanAttributes(dom.Element element, FigureSanitizeResultBuilder removed) {
  final List<Object> keys = element.attributes.keys.toList(growable: false);
  for (final Object rawKey in keys) {
    final String name = _nameOf(rawKey);
    final String value = element.attributes[rawKey] ?? '';
    if (!_allowedAttrs.contains(name)) {
      element.attributes.remove(rawKey);
      removed.attributes.add(name);
      continue;
    }
    if (name == 'style') {
      final String cleaned = _cleanStyle(value);
      if (cleaned.isNotEmpty) {
        element.attributes[rawKey] = cleaned;
      } else {
        element.attributes.remove(rawKey);
        removed.styles.add('style');
      }
      continue;
    }
    if (name == 'dir' && !_dirValues.contains(value.toLowerCase())) {
      element.attributes.remove(rawKey);
      removed.attributes.add(name);
      continue;
    }
    if (name == 'direction' && !_dirValues.contains(value.toLowerCase())) {
      element.attributes.remove(rawKey);
      removed.attributes.add(name);
      continue;
    }
    if (name == 'role' && !_roleValues.contains(value.toLowerCase())) {
      element.attributes.remove(rawKey);
      removed.attributes.add(name);
      continue;
    }
    if (_unsafeValue(name, value)) {
      element.attributes.remove(rawKey);
      removed.attributes.add(name);
    }
  }
}

class FigureSanitizeResultBuilder {
  final Set<String> tags = <String>{};
  final Set<String> attributes = <String>{};
  final Set<String> styles = <String>{};
}

/// Sanitises one static figure. Returns the cleaned markup, or a reason the
/// drawing cannot be shown safely or completely.
FigureSanitizeResult sanitizeFigureContent(
  String content, {
  String format = 'svg',
}) {
  final String raw = content;
  if (raw.trim().isEmpty) return FigureSanitizeResult.reject('empty');
  if (format == 'interactive') {
    return FigureSanitizeResult._(ok: true, html: raw);
  }

  final dom.DocumentFragment fragment = html_parser.parseFragment(raw);
  final FigureSanitizeResultBuilder removed = FigureSanitizeResultBuilder();

  for (final dom.Element element in fragment.querySelectorAll('*').toList()) {
    final String tag = element.localName?.toLowerCase() ?? '';
    if (_dangerousTags.contains(tag)) {
      removed.tags.add(tag);
      element.remove();
      continue;
    }
    if (!_allowedTags.contains(tag)) {
      removed.tags.add(tag);
      final dom.Node? parent = element.parentNode;
      if (parent == null) continue;
      final List<dom.Node> children = element.nodes.toList(growable: false);
      final int index = parent.nodes.indexOf(element);
      element.remove();
      for (int offset = 0; offset < children.length; offset += 1) {
        parent.nodes.insert(index + offset, children[offset]);
      }
      continue;
    }
    _cleanAttributes(element, removed);
  }

  final List<dom.Element> svgs = fragment.querySelectorAll('svg');
  if (svgs.isEmpty) return FigureSanitizeResult.reject('no_svg');
  for (final dom.Element svg in svgs) {
    final String box =
        svg.attributes['viewBox'] ?? svg.attributes['viewbox'] ?? '';
    if (box.trim().isEmpty) return FigureSanitizeResult.reject('no_viewbox');
  }
  if (format == 'svg') {
    final List<dom.Element> roots = fragment.children;
    if (roots.length != 1 ||
        (roots.first.localName?.toLowerCase() ?? '') != 'svg') {
      return FigureSanitizeResult.reject('not_svg');
    }
  }

  return FigureSanitizeResult._(
    ok: true,
    html: fragment.outerHtml,
    removedTags: removed.tags,
    removedAttributes: removed.attributes,
    removedStyles: removed.styles,
  );
}

/// Every sanitised `<svg>` element inside a static figure, outer markup
/// included, in document order. A drawing is rendered from these strings.
List<String> figureSvgDocuments(String sanitizedHtml) {
  final dom.DocumentFragment fragment = html_parser.parseFragment(sanitizedHtml);
  return fragment
      .querySelectorAll('svg')
      .map((dom.Element svg) => svg.outerHtml)
      .toList(growable: false);
}
