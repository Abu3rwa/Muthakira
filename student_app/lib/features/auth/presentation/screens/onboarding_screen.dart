import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_context.dart';
import '../../../../app/app_routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../shared/screens/system_screens.dart';
import '../../../../shared/widgets/primary_button.dart';
import 'onboarding_art.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _saving = false;
  String? _error;

  static const _steps = <({String label, String title, String body})>[
    (
      label: 'منهج كامل',
      title: 'الدروس كاملة، لا ملخصات',
      body:
          'كل درس من منهج الشهادة السودانية كما هو في الكتاب المدرسي، بالتفصيل الذي تحتاجه.',
    ),
    (
      label: 'امتحانات محلولة',
      title: 'السنوات السابقة بين يديك',
      body:
          'تدرّب على امتحانات السنوات السابقة، وشاهد الإجابة الصحيحة محددة داخل ورقة الامتحان.',
    ),
    (
      label: 'تدريب فوري',
      title: 'تدرّب بعد كل درس',
      body:
          'بعد كل درس، أسئلة تختبر فهمك مباشرة. جرّب السؤال أعلاه: اضغط على الإجابة وشاهد النتيجة.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _finish(String destination) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.services.prefs.setOnboardingDone();
    } on Exception {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'تعذر حفظ الإعداد. حاول مرة أخرى.';
      });
      return;
    }
    if (mounted) context.go(destination);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final double gutter = AppSpacing.gutterOf(context);
    return Localizations.override(
      context: context,
      locale: const Locale('ar'),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: PopScope<Object?>(
          canPop: _page == 0,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop && !_saving && _page > 0) _goTo(_page - 1);
          },
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: gutter,
                          vertical: 8,
                        ),
                        child: Row(
                          children: <Widget>[
                            const AppMark(size: 36),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'باكر',
                                style: text.headlineSmall?.copyWith(
                                  fontFamily: AppType.readingFamily,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _finish(Routes.welcome),
                              child: const Text('تخطي'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: PageView.builder(
                          key: const ValueKey('onboarding-pages'),
                          controller: _controller,
                          itemCount: _steps.length,
                          physics: _saving
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          onPageChanged: (int page) =>
                              setState(() => _page = page),
                          itemBuilder: (BuildContext context, int index) {
                            final step = _steps[index];
                            return LayoutBuilder(
                              builder:
                                  (
                                    BuildContext context,
                                    BoxConstraints constraints,
                                  ) {
                                    return SingleChildScrollView(
                                      key: PageStorageKey<String>(
                                        'onboarding-step-$index',
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: gutter + 8,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: constraints.maxHeight,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: <Widget>[
                                            const SizedBox(height: 12),
                                            if (index == 2)
                                              const OnboardingArt(step: 2)
                                            else
                                              ExcludeSemantics(
                                                child: SizedBox(
                                                  height:
                                                      (constraints.maxHeight *
                                                              .48)
                                                          .clamp(150.0, 270.0),
                                                  width: double.infinity,
                                                  child: OnboardingArt(
                                                    step: index,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(height: 20),
                                            DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: colors.primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadii.pill,
                                                    ),
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 6,
                                                    ),
                                                child: Text(
                                                  step.label,
                                                  style: text.labelLarge
                                                      ?.copyWith(
                                                        color: colors
                                                            .onPrimaryContainer,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            Semantics(
                                              header: true,
                                              child: Text(
                                                step.title,
                                                textAlign: TextAlign.center,
                                                style: text.headlineMedium
                                                    ?.copyWith(
                                                      fontFamily:
                                                          AppType.readingFamily,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      height: 1.4,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              step.body,
                                              textAlign: TextAlign.center,
                                              style: text.bodyLarge?.copyWith(
                                                color: colors.onSurfaceVariant,
                                                height: 1.65,
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Semantics(
                              label:
                                  'الخطوة ${const ['١', '٢', '٣'][_page]} من ٣',
                              liveRegion: true,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  for (
                                    int index = 0;
                                    index < _steps.length;
                                    index++
                                  )
                                    Container(
                                      width: index == _page ? 28 : 8,
                                      height: 8,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: index == _page
                                            ? colors.primary
                                            : colors.outlineVariant,
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (_error != null) ...<Widget>[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  style: text.bodyMedium?.copyWith(
                                    color: colors.error,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Row(
                              children: <Widget>[
                                if (_page > 0) ...<Widget>[
                                  IconButton.outlined(
                                    tooltip: 'السابق',
                                    onPressed: _saving
                                        ? null
                                        : () => _goTo(_page - 1),
                                    icon: const Icon(Icons.arrow_back_rounded),
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size(52, 52),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: PrimaryButton(
                                    label: _page == _steps.length - 1
                                        ? 'ابدأ الآن'
                                        : 'التالي',
                                    icon: Icons.arrow_forward_rounded,
                                    isLoading: _saving,
                                    onPressed: _saving
                                        ? null
                                        : () => _page == _steps.length - 1
                                              ? _finish(Routes.signup)
                                              : _goTo(_page + 1),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _finish(Routes.login),
                              child: const Text(
                                'لديك حساب؟ تسجيل الدخول',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
