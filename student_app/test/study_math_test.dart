import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_math.dart';

const TextStyle _base = TextStyle(fontSize: 16, color: Colors.black);

Widget _app(Widget child, {String language = 'ar'}) => MaterialApp(
  theme: AppTheme.light(),
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

String _text(List<InlineSpan> spans) {
  final StringBuffer buffer = StringBuffer();
  void visit(InlineSpan span) {
    if (span is! TextSpan) return;
    if (span.text != null) buffer.write(span.text);
    for (final InlineSpan child in span.children ?? const <InlineSpan>[]) {
      visit(child);
    }
  }

  for (final InlineSpan span in spans) {
    visit(span);
  }
  return buffer.toString();
}

void main() {
  test('fractions, roots, scripts and upright text stay supported', () {
    final MathRendering rendered = renderMath(
      r'\frac{1}{2} + \sqrt[3]{x} + x^2 + \text{cm}',
      _base,
    );

    expect(rendered.degraded, isFalse);
    expect(rendered.spans.whereType<WidgetSpan>(), hasLength(3));
    expect(_text(rendered.spans), contains('cm'));
    expect(_text(rendered.spans), isNot(contains(r'\')));
  });

  test('every environment the API accepts renders without degrading', () {
    const Map<String, String> environments = <String, String>{
      'matrix': r'\begin{matrix} a & b \\ c & d \end{matrix}',
      'pmatrix': r'\begin{pmatrix} a & b \\ c & d \end{pmatrix}',
      'bmatrix': r'\begin{bmatrix} a & b \\ c & d \end{bmatrix}',
      'Bmatrix': r'\begin{Bmatrix} a & b \\ c & d \end{Bmatrix}',
      'vmatrix': r'\begin{vmatrix} a & b \\ c & d \end{vmatrix}',
      'Vmatrix': r'\begin{Vmatrix} a & b \\ c & d \end{Vmatrix}',
      'smallmatrix': r'\begin{smallmatrix} a & b \\ c & d \end{smallmatrix}',
      'cases': r'\begin{cases} x & 1 \\ y & 2 \end{cases}',
      'dcases': r'\begin{dcases} x & 1 \\ y & 2 \end{dcases}',
      'rcases': r'\begin{rcases} x & 1 \\ y & 2 \end{rcases}',
      'array': r'\begin{array}{c|c} a & b \\ c & d \end{array}',
      'aligned': r'\begin{aligned} x &= 1 \\ y &= 2 \end{aligned}',
      'alignedat': r'\begin{alignedat}{2} x &= 1 \\ y &= 2 \end{alignedat}',
      'gathered': r'\begin{gathered} a \\ b \end{gathered}',
      'split': r'\begin{split} x &= 1 \end{split}',
      'subarray': r'\begin{subarray}{c} a \\ b \end{subarray}',
    };

    for (final MapEntry<String, String> entry in environments.entries) {
      final MathRendering rendered = renderMath(entry.value, _base);
      expect(rendered.degraded, isFalse, reason: entry.key);
      expect(_text(rendered.spans), isNot(contains(r'\')), reason: entry.key);
    }
  });

  test('accents, fonts, delimiters and operators stay supported', () {
    const List<String> formulas = <String>[
      r'\hat{x}',
      r'\bar{x}',
      r'\vec{v}',
      r'\overline{AB}',
      r'\underline{x}',
      r'\overset{a}{=}',
      r'\underset{b}{=}',
      r'\boxed{x}',
      r'\mathbf{F}',
      r'\mathcal{L}',
      r'\left( x \right)',
      r'\left\{ x \right\}',
      r'\sum_{i=1}^{n} i',
      r'\int_0^1 x \, dx',
      r'\lim_{x \to 0} \frac{\sin x}{x}',
      r'\binom{n}{k}',
      r'\sqrt[3]{x}',
      r'\pmod{7}',
      r'\sin x + \cos y',
      r'\alpha \times \Omega \le \infty',
      r'\begin{pmatrix} \frac{1}{2} & \hat{x} \\ \vec{v} & 2 \end{pmatrix}',
    ];

    for (final String formula in formulas) {
      expect(renderMath(formula, _base).degraded, isFalse, reason: formula);
    }
  });

  test('unknown commands and environments degrade instead of showing names', () {
    for (final String formula in <String>[
      r'\unknownmacro{x}',
      r'\begin{notAMatrix} a & b \end{notAMatrix}',
      r'\begin{matrix} a & b',
      r'\left( x \middle| y \right',
    ]) {
      final MathRendering rendered = renderMath(
        formula,
        _base,
        plain: 'صيغة مقروءة',
      );
      expect(rendered.degraded, isTrue, reason: formula);
      expect(_text(rendered.spans), 'صيغة مقروءة');
    }
  });

  test('readable fallback strips control sequences', () {
    expect(readableTex(r'\frac{1}{2}'), isNot(contains(r'\')));
    expect(readableTex(r'\frac{1}{2}'), contains('1'));
    expect(readableTex(r'\alpha + \beta'), contains('α'));
    expect(readableTex(r'\unknownmacro{x}'), isNot(contains(r'\')));
  });

  testWidgets('matrices, cases and aligned rows draw content in order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MathText(
              r'\begin{pmatrix} 1 & 2 \\ 3 & 4 \end{pmatrix}',
              plain: 'مصفوفة',
            ),
            MathText(r'\begin{cases} x & 1 \\ y & 2 \end{cases}', plain: 'حالات'),
            MathText(r'\begin{aligned} a &= 1 \\ b &= 2 \end{aligned}', plain: 'محاذاة'),
          ],
        ),
      ),
    );

    expect(find.bySemanticsLabel('مصفوفة'), findsOneWidget);
    expect(find.text('('), findsOneWidget);
    expect(find.text(')'), findsOneWidget);
    expect(find.textContaining('1', findRichText: true), findsWidgets);
    expect(find.textContaining('4', findRichText: true), findsWidgets);
    expect(find.text('{'), findsOneWidget);
    expect(find.textContaining('2', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unsupported formula shows words and a quiet note', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const MathText(r'\unknownmacro{x}', plain: 'جذر تكعيبي')),
    );

    expect(find.text('جذر تكعيبي'), findsOneWidget);
    expect(find.text('الصيغة معروضة بالكلمات.'), findsOneWidget);
    expect(find.textContaining('unknownmacro'), findsNothing);
    expect(find.textContaining(r'\'), findsNothing);
  });
}
