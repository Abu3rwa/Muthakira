import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/config/constants.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/utils/bidi.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/practice/presentation/answer_input.dart';
import 'package:student_app/features/practice/presentation/practice_panels.dart';
import 'package:student_app/shared/widgets/app_shell.dart';

const Question _arabicMcq = Question(
  id: 'q1',
  path: '1',
  type: 'mcq',
  text: 'ما الذي يحدد، بحسب النص، نمط تفكير الإنسان في البداية؟',
  options: <String>[
    'الرغبة في المال',
    'الحرص على الشهرة',
    'الدافع إلى العبادة',
    'حب السفر',
  ],
);

Widget _app(Locale locale, Widget child) => MaterialApp(
  theme: AppTheme.light(),
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('option letters across alphabets', () {
    test('a Latin key maps to the same option index', () {
      expect(optionIndexForLetter('C'), 2);
      expect(optionIndexForLetter('c'), 2);
      expect(optionIndexForLetter('ج'), 2);
      expect(optionIndexForLetter('هـ'), 4);
      expect(optionIndexForLetter('ه'), 4);
      expect(optionIndexForLetter(''), -1);
    });

    testWidgets('the correct Arabic option is ticked for a legacy Latin key', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Locale('ar'),
          AnswerInput(
            question: _arabicMcq,
            letters: AppConstants.arabicLetters,
            initial: 'ج',
            enabled: false,
            revealedKey: 'C',
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.cancel_rounded), findsNothing);
    });

    testWidgets('the answer key names the letter and the option text', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          const Locale('ar'),
          Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(
        answerKeyLabel(context, _arabicMcq, 'C', AppConstants.arabicLetters),
        'ج. الدافع إلى العبادة',
      );
    });
  });

  group('bidi isolation', () {
    test('a Latin quote keeps its reading order inside Arabic text', () {
      const String message =
          'يقول النص: "Islam, the preserved form of religion"؛ لذا الكلمة preserved.';
      final String isolated = isolateLatinRuns(message);
      expect(isolated, contains('Islam, the preserved form of religion'));
      expect(isolated, contains('\u2066'));
      expect(isolated, contains('\u2069'));
    });

    test('single-language text is untouched', () {
      expect(isolateLatinRuns('نص عربي فقط'), 'نص عربي فقط');
      expect(isolateLatinRuns('English only'), 'English only');
    });
  });

  group('tab bar visibility', () {
    test('hidden during a practice run, shown everywhere else', () {
      expect(showsTabBar('/practice/session/abc'), isFalse);
      expect(showsTabBar('/practice/session/abc/result'), isFalse);
      expect(showsTabBar('/practice/adaptive/abc'), isFalse);
      expect(showsTabBar('/practice/adaptive'), isTrue);
      expect(showsTabBar('/practice'), isTrue);
      expect(showsTabBar('/home'), isTrue);
    });
  });
}
