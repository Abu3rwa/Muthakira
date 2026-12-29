import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';

/// Product-style art for the onboarding steps. Steps 1 and 2 preview a real
/// screen; the last step is live: the student answers a sample question.
class OnboardingArt extends StatelessWidget {
  const OnboardingArt({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    switch (step) {
      case 0:
        return const _LessonReaderMock();
      case 1:
        return const _ExamPaperMock();
      default:
        return const OnboardingDemo();
    }
  }
}

Widget _scaled(Widget child) => Center(
  child: FittedBox(fit: BoxFit.scaleDown, child: child),
);

class _MockFrame extends StatelessWidget {
  const _MockFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: 300,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow.withValues(alpha: .05),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelSmall?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonReaderMock extends StatelessWidget {
  const _LessonReaderMock();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return _scaled(
      _MockFrame(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                _Pill(
                  label: 'النحو',
                  background: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                ),
                _Pill(
                  label: 'الصف الثالث الثانوي',
                  background: colors.surfaceContainer,
                  foreground: colors.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'المرفوعات من الأسماء',
              style: text.titleMedium?.copyWith(
                fontFamily: AppType.readingFamily,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'الدرس ٢ من ١٢',
              style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: AppSpacing.sm),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  const TextSpan(text: 'العلمُ نورٌ يهدي صاحبه، و'),
                  TextSpan(
                    text: 'المرفوعاتُ',
                    style: TextStyle(
                      backgroundColor: colors.primaryContainer,
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(
                    text:
                        ' أربعة: الفاعل، ونائب الفاعل، والمبتدأ، وخبر المبتدأ.',
                  ),
                ],
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(
                fontFamily: AppType.readingFamily,
                fontSize: 13,
                height: 1.8,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: LinearProgressIndicator(
                      value: .35,
                      minHeight: 6,
                      backgroundColor: colors.surfaceContainerHigh,
                      color: colors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '٣٥٪',
                  style: text.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _AnswerState { idle, correct, wrong }

class _ExamPaperMock extends StatelessWidget {
  const _ExamPaperMock();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return _scaled(
      _MockFrame(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                _Pill(
                  label: 'امتحان ٢٠٢٤',
                  background: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                ),
                _Pill(
                  label: 'الإجابات ظاهرة',
                  background: colors.tertiaryContainer,
                  foreground: colors.onTertiaryContainer,
                  icon: Icons.check_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '٤) ما إعراب كلمة «نورٌ» في «العلمُ نورٌ»؟',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const _AnswerRow(
              letter: 'أ',
              label: 'خبر مرفوع',
              state: _AnswerState.correct,
            ),
            const SizedBox(height: 6),
            const _AnswerRow(letter: 'ب', label: 'فاعل مرفوع'),
            const SizedBox(height: 6),
            const _AnswerRow(letter: 'ج', label: 'مفعول به منصوب'),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: colors.tertiary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'الإجابة الصحيحة محددة بالأخضر',
                    style: text.labelSmall?.copyWith(color: colors.tertiary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.letter,
    required this.label,
    this.state = _AnswerState.idle,
  });

  final String letter;
  final String label;
  final _AnswerState state;

  @override
  Widget build(BuildContext context) => _AnswerBody(
    letter: letter,
    label: label,
    state: state,
    background: null,
    onTap: null,
    motion: Duration.zero,
  );
}

class OnboardingDemo extends StatefulWidget {
  const OnboardingDemo({super.key});

  @override
  State<OnboardingDemo> createState() => _OnboardingDemoState();
}

class _OnboardingDemoState extends State<OnboardingDemo> {
  static const List<String> _options = <String>[
    'مبتدأ مرفوع',
    'فاعل مرفوع',
    'مفعول به منصوب',
  ];
  static const int _correct = 0;
  static const String _letters = 'أبج';

  int? _picked;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final Duration motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDurations.fast;
    final bool answered = _picked != null;
    return _scaled(
      _MockFrame(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                _Pill(
                  label: 'سؤال تجريبي',
                  background: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    answered ? 'أعد المحاولة' : 'اضغط على الإجابة',
                    textAlign: TextAlign.end,
                    style: text.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (answered)
                  IconButton(
                    tooltip: 'إعادة السؤال',
                    onPressed: () => setState(() => _picked = null),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'ما إعراب «العلمُ» في «العلمُ نورٌ»؟',
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (int index = 0; index < _options.length; index++) ...<Widget>[
              _AnswerBody(
                letter: _letters[index],
                label: _options[index],
                state: _stateFor(index),
                background: colors.surfaceContainer,
                onTap: answered ? null : () => setState(() => _picked = index),
                motion: motion,
              ),
              if (index < _options.length - 1) const SizedBox(height: 6),
            ],
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 18,
              child: _DemoFeedback(
                picked: _picked,
                correct: _correct,
                correctLabel: _options[_correct],
              ),
            ),
          ],
        ),
      ),
    );
  }

  _AnswerState _stateFor(int index) {
    if (_picked == null) return _AnswerState.idle;
    if (index == _correct) return _AnswerState.correct;
    if (index == _picked) return _AnswerState.wrong;
    return _AnswerState.idle;
  }
}

class _AnswerBody extends StatelessWidget {
  const _AnswerBody({
    required this.letter,
    required this.label,
    required this.state,
    required this.background,
    required this.onTap,
    required this.motion,
  });

  final String letter;
  final String label;
  final _AnswerState state;
  final Color? background;
  final VoidCallback? onTap;
  final Duration motion;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final bool correct = state == _AnswerState.correct;
    final bool wrong = state == _AnswerState.wrong;
    final Color fill = correct
        ? colors.tertiaryContainer
        : wrong
        ? colors.errorContainer
        : background ?? colors.surfaceContainer;
    final Color border = correct
        ? colors.tertiary
        : wrong
        ? colors.error
        : colors.outlineVariant;
    final Color foreground = correct
        ? colors.onTertiaryContainer
        : wrong
        ? colors.onErrorContainer
        : colors.onSurface;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surfaceContainerLowest,
              border: Border.all(color: border),
            ),
            child: Text(
              letter,
              style: text.labelSmall?.copyWith(color: foreground),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(
                color: foreground,
                fontWeight: correct ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          if (correct)
            Icon(Icons.check_circle_rounded, size: 17, color: colors.tertiary)
          else if (wrong)
            Icon(Icons.cancel_rounded, size: 17, color: colors.error),
        ],
      ),
    );
    final Widget surface = AnimatedContainer(
      duration: motion,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: border),
      ),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? row : InkWell(onTap: onTap, child: row),
      ),
    );
    return Semantics(
      button: onTap != null,
      selected: state != _AnswerState.idle,
      child: surface,
    );
  }
}

class _DemoFeedback extends StatelessWidget {
  const _DemoFeedback({
    required this.picked,
    required this.correct,
    required this.correctLabel,
  });

  final int? picked;
  final int correct;
  final String correctLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final bool done = picked != null;
    final bool right = picked == correct;
    final String message = !done
        ? 'اختر إجابة واحدة'
        : right
        ? 'أحسنت! «العلمُ» $correctLabel.'
        : 'ليست هذه. الصحيح: «$correctLabel».';
    final Color color = !done
        ? colors.onSurfaceVariant
        : right
        ? colors.tertiary
        : colors.error;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: <Widget>[
          Icon(
            !done
                ? Icons.touch_app_rounded
                : right
                ? Icons.check_circle_rounded
                : Icons.info_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelMedium?.copyWith(
                color: color,
                fontWeight: done ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
