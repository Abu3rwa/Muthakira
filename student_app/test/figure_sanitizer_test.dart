import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/figure_sanitizer.dart';

const List<String> _forbidden = <String>[
  '<script',
  '<style',
  '<iframe',
  '<object',
  '<embed',
  '<image',
  '<foreignobject',
  '<meta',
  '<link',
  '<base',
  '<template',
  '<math',
  '<form',
  '<img',
  'onerror=',
  'onclick=',
  'onload=',
  'javascript:',
  'vbscript:',
  'data:image',
  'https://evil.test',
  'url(',
  '@import',
  'expression',
];

void main() {
  group('figure sanitizer XSS fixtures', () {
    final List<dynamic> cases =
        jsonDecode(File('test/fixtures/figure-xss.json').readAsStringSync())
            as List<dynamic>;

    for (final dynamic entry in cases) {
      final Map<String, dynamic> testCase = entry as Map<String, dynamic>;
      test(testCase['name'] as String, () {
        final FigureSanitizeResult result = sanitizeFigureContent(
          testCase['content'] as String,
          format: 'html',
        );
        expect(result.ok, isTrue, reason: result.reason);
        final String lower = result.html.toLowerCase();
        for (final String needle in _forbidden) {
          expect(
            lower.contains(needle),
            isFalse,
            reason: '${testCase['name']} leaked $needle',
          );
        }
      });
    }
  });

  group('figure sanitizer content rules', () {
    test('keeps a safe drawing intact', () {
      const String content =
          '<svg viewBox="0 0 10 10"><rect width="10" height="10" '
          'fill="var(--fig-accent)"/></svg>';
      final FigureSanitizeResult result = sanitizeFigureContent(content);
      expect(result.ok, isTrue);
      expect(result.html, contains('viewBox="0 0 10 10"'));
      expect(result.html, contains('var(--fig-accent)'));
    });

    test('keeps an html figure wrapper around its drawing', () {
      const String content =
          '<div class="fig"><svg viewBox="0 0 10 10"><rect width="10"/>'
          '</svg><p class="cap">شكل ١</p></div>';
      final FigureSanitizeResult result =
          sanitizeFigureContent(content, format: 'html');
      expect(result.ok, isTrue);
      expect(result.html, contains('<p class="cap">'));
      expect(result.html, contains('<svg'));
    });

    test('drops an event attribute and reports it', () {
      const String content =
          '<svg viewBox="0 0 10 10" onload="alert(1)"><rect width="10"/></svg>';
      final FigureSanitizeResult result = sanitizeFigureContent(content);
      expect(result.ok, isTrue);
      expect(result.removedAttributes, contains('onload'));
      expect(result.html, isNot(contains('onload')));
    });

    test('drops an unsafe style declaration and reports it', () {
      const String content =
          '<svg viewBox="0 0 10 10"><rect style="fill:url(#a);stroke:red"/>'
          '</svg>';
      final FigureSanitizeResult result = sanitizeFigureContent(content);
      expect(result.ok, isTrue);
      expect(result.html, contains('stroke: red'));
      expect(result.html, isNot(contains('url(')));

      final FigureSanitizeResult emptied = sanitizeFigureContent(
        '<svg viewBox="0 0 10 10"><rect style="fill:url(#a)"/></svg>',
      );
      expect(emptied.html, isNot(contains('style=')));
      expect(emptied.removedStyles, contains('style'));
    });

    test('rejects empty content', () {
      expect(sanitizeFigureContent('   ').reason, 'empty');
    });

    test('rejects markup without a drawing', () {
      expect(
        sanitizeFigureContent('<p>hello</p>', format: 'html').reason,
        'no_svg',
      );
    });

    test('rejects an svg without a viewBox', () {
      expect(
        sanitizeFigureContent('<svg><rect width="1"/></svg>').reason,
        'no_viewbox',
      );
    });

    test('rejects an svg figure that is not a single svg root', () {
      expect(
        sanitizeFigureContent(
          '<p>x</p><svg viewBox="0 0 1 1"><rect width="1"/></svg>',
        ).reason,
        'not_svg',
      );
    });

    test('interactive documents pass through verbatim', () {
      const String content = '<html><body><script>draw()</script></body></html>';
      final FigureSanitizeResult result =
          sanitizeFigureContent(content, format: 'interactive');
      expect(result.ok, isTrue);
      expect(result.html, content);
    });
  });

  group('figureSvgDocuments', () {
    test('returns every drawing in document order', () {
      const String html =
          '<div><svg viewBox="0 0 1 1"><rect width="1"/></svg>'
          '<p>note</p><svg viewBox="0 0 2 2"><circle r="1"/></svg></div>';
      final List<String> documents = figureSvgDocuments(html);
      expect(documents, hasLength(2));
      expect(documents.first, contains('viewBox="0 0 1 1"'));
      expect(documents.last, contains('<circle'));
    });
  });
}
