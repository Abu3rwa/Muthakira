/// Renders a library figure that is addressed by `[[fig:key]]` or a `figure`
/// block: a sanitised inline SVG, a sanitised HTML document, or an interactive
/// page isolated in a WebView.
///
/// Figures reach this widget from two places: the library sync stores them on
/// the device (resolved through [StudySubjectScope]) and an exam paper carries
/// its own copies (resolved through [FigureOverrideScope]). Both go through the
/// same device-side sanitiser, so content sanitised earlier can never become
/// the only gate.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../../app/app_context.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../shared/widgets/content_text.dart';
import '../../../activities/domain/activity_sanitizer.dart';
import '../../domain/figure_sanitizer.dart';
import '../../domain/study_blocks.dart';
import '../../domain/study_figure.dart';
import 'study_block_view.dart';

/// The subject whose figures the descendants may resolve from the device.
class StudySubjectScope extends InheritedWidget {
  const StudySubjectScope({
    super.key,
    required this.subjectId,
    required super.child,
  });

  final String subjectId;

  static String? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<StudySubjectScope>()
      ?.subjectId;

  @override
  bool updateShouldNotify(StudySubjectScope oldWidget) =>
      oldWidget.subjectId != subjectId;
}

/// Figures that travel with a payload (an exam paper, an answer-key response)
/// instead of living in the synced subject library.
class FigureOverrideScope extends InheritedWidget {
  const FigureOverrideScope({
    super.key,
    required this.figures,
    required super.child,
  });

  final Map<String, StudyFigure> figures;

  static Map<String, StudyFigure>? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<FigureOverrideScope>()
      ?.figures;

  @override
  bool updateShouldNotify(FigureOverrideScope oldWidget) =>
      !identical(oldWidget.figures, figures);
}

/// One figure. The key is resolved in order: an inline figure handed to the
/// widget, the payload scope, then the subject library on the device.
class StoredFigureView extends StatefulWidget {
  const StoredFigureView({
    super.key,
    required this.figureKey,
    this.figure,
    this.display = 'full',
    this.showCaption = true,
    this.title,
  });

  final String figureKey;
  final StudyFigure? figure;
  final String display;
  final bool showCaption;
  final String? title;

  @override
  State<StoredFigureView> createState() => _StoredFigureViewState();
}

class _StoredFigureViewState extends State<StoredFigureView> {
  Future<StudyFigure?>? _lookup;
  String? _lookupKey;

  Future<StudyFigure?> _resolve(String subjectId) {
    final String cacheKey = '$subjectId|${widget.figureKey}';
    if (_lookup == null || _lookupKey != cacheKey) {
      _lookupKey = cacheKey;
      _lookup = context.services.studyRepository.figure(
        subjectId,
        widget.figureKey,
      );
    }
    return _lookup!;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.figureKey.trim().isEmpty) return const SizedBox.shrink();
    final StudyFigure? inline =
        widget.figure ??
        FigureOverrideScope.maybeOf(context)?[widget.figureKey];
    if (inline != null) {
      return _FigureCanvas(
        figure: inline,
        display: widget.display,
        showCaption: widget.showCaption,
        title: widget.title,
      );
    }
    final String? subjectId = StudySubjectScope.maybeOf(context);
    if (subjectId == null) {
      return _FigureProblem(
        message: context.l10n.figureNoSubject,
        icon: Icons.image_outlined,
      );
    }
    return FutureBuilder<StudyFigure?>(
      future: _resolve(subjectId),
      builder: (BuildContext context, AsyncSnapshot<StudyFigure?> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 96,
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return _FigureProblem(
            message: context.l10n.figureUnavailable,
            icon: Icons.broken_image_outlined,
          );
        }
        final StudyFigure? figure = snapshot.data;
        if (figure == null) {
          return _FigureProblem(
            message: context.l10n.figureMissing,
            hint: context.l10n.figureMissingHint,
            icon: Icons.image_not_supported_outlined,
          );
        }
        return _FigureCanvas(
          figure: figure,
          display: widget.display,
          showCaption: widget.showCaption,
          title: widget.title,
        );
      },
    );
  }
}

class _FigureCanvas extends StatelessWidget {
  const _FigureCanvas({
    required this.figure,
    required this.display,
    required this.showCaption,
    this.title,
  });

  final StudyFigure figure;
  final String display;
  final bool showCaption;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final String heading = (title ?? figure.title ?? '').trim();
    final Widget canvas = Semantics(
      container: true,
      image: true,
      label: figure.accessibleLabel,
      child: ColoredBox(
        color: Colors.white,
        child: figure.isInteractive
            ? _InteractiveFigure(figure: figure, inline: display == 'inline')
            : _StaticFigure(
                figure: figure,
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
      ),
    );
    final Widget zoomAction = TextButton.icon(
      key: const ValueKey<String>('figure-zoom-action'),
      onPressed: () => openStudyFigure(context, figure),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.onSurfaceLight,
        minimumSize: const Size(48, 40),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      icon: const Icon(Icons.zoom_out_map, size: 16),
      label: Text(context.l10n.figureZoom),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (heading.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: ContentText(heading, style: context.text.labelLarge),
          ),
        // The zoom action never sits over the drawing: an interactive page
        // owns its whole frame (its «التالي» sits in the RTL bottom-left), and
        // a static drawing may reach any corner too.
        ClipRRect(
          borderRadius: AppRadii.cardAll,
          child: figure.isInteractive
              ? canvas
              : GestureDetector(
                  onTap: () => openStudyFigure(context, figure),
                  child: canvas,
                ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: zoomAction,
        ),
        if (showCaption && (figure.caption?.trim().isNotEmpty ?? false))
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: ContentText(
              figure.caption!,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> openStudyFigure(BuildContext context, StudyFigure figure) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => _FigureViewer(figure: figure)),
    );

class _FigureViewer extends StatefulWidget {
  const _FigureViewer({required this.figure});

  final StudyFigure figure;

  @override
  State<_FigureViewer> createState() => _FigureViewerState();
}

class _FigureViewerState extends State<_FigureViewer> {
  final TransformationController _transform = TransformationController();
  Offset _doubleTapPosition = Offset.zero;
  Size? _size;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _reset() => _transform.value = Matrix4.identity();

  void _doubleTap() {
    if (_transform.value.getMaxScaleOnAxis() > 1.01) {
      _reset();
      return;
    }
    final Size size = _size!;
    final Offset point = _transform.toScene(_doubleTapPosition);
    const double scale = 2.5;
    _transform.value = Matrix4.identity()
      ..translate(
        (_doubleTapPosition.dx - point.dx * scale).clamp(
          size.width * (1 - scale),
          0.0,
        ),
        (_doubleTapPosition.dy - point.dy * scale).clamp(
          size.height * (1 - scale),
          0.0,
        ),
      )
      ..scale(scale);
  }

  Widget _scene(Size size) => SizedBox.fromSize(
    size: size,
    child: ColoredBox(
      color: Colors.white,
      child: Center(
        child: _StaticFigure(figure: widget.figure, maxHeight: size.height),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: context.l10n.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.figure.title ?? widget.figure.accessibleLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          if (!widget.figure.isInteractive)
            IconButton(
              icon: const Icon(Icons.restart_alt),
              tooltip: context.l10n.figureReset,
              onPressed: _reset,
            ),
        ],
      ),
      body: SafeArea(
        child: widget.figure.isInteractive
            ? SingleChildScrollView(
                child: _InteractiveFigure(figure: widget.figure, inline: false),
              )
            : Column(
                children: <Widget>[
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final Size size = constraints.biggest;
                        if (_size != null && _size != size) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _reset();
                          });
                        }
                        _size = size;
                        final Size miniature = Size(
                          math.min(112, 96 * size.aspectRatio),
                          math.min(96, 112 / size.aspectRatio),
                        );
                        return Stack(
                          children: <Widget>[
                            GestureDetector(
                              onDoubleTapDown: (TapDownDetails details) =>
                                  _doubleTapPosition = details.localPosition,
                              onDoubleTap: _doubleTap,
                              child: InteractiveViewer(
                                key: const ValueKey<String>(
                                  'figure-zoom-viewer',
                                ),
                                transformationController: _transform,
                                minScale: 1,
                                maxScale: 5,
                                child: Semantics(
                                  image: true,
                                  label: widget.figure.accessibleLabel,
                                  child: _scene(size),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              end: AppSpacing.sm,
                              bottom: AppSpacing.sm,
                              child: AnimatedBuilder(
                                animation: _transform,
                                child: ExcludeSemantics(
                                  child: _scene(miniature),
                                ),
                                builder: (BuildContext context, Widget? child) {
                                  if (_transform.value.getMaxScaleOnAxis() <=
                                      1.01) {
                                    return const SizedBox.shrink();
                                  }
                                  final Rect visible = Rect.fromPoints(
                                    _transform.toScene(Offset.zero),
                                    _transform.toScene(
                                      Offset(size.width, size.height),
                                    ),
                                  ).intersect(Offset.zero & size);
                                  return IgnorePointer(
                                    child: Semantics(
                                      label: context.l10n.figureOverview,
                                      child: Container(
                                        key: const ValueKey<String>(
                                          'figure-minimap',
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: AppColors.primaryLight,
                                            width: 2,
                                          ),
                                          boxShadow: const <BoxShadow>[
                                            BoxShadow(
                                              color: Colors.black26,
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: SizedBox.fromSize(
                                          size: miniature,
                                          child: Stack(
                                            children: <Widget>[
                                              child!,
                                              Positioned.fromRect(
                                                rect: Rect.fromLTRB(
                                                  visible.left /
                                                      size.width *
                                                      miniature.width,
                                                  visible.top /
                                                      size.height *
                                                      miniature.height,
                                                  visible.right /
                                                      size.width *
                                                      miniature.width,
                                                  visible.bottom /
                                                      size.height *
                                                      miniature.height,
                                                ),
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: AppColors
                                                        .primaryLight
                                                        .withValues(
                                                          alpha: 0.12,
                                                        ),
                                                    border: Border.all(
                                                      color: AppColors
                                                          .primaryLight,
                                                      width: 2,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Text(
                      context.l10n.figureZoomHint,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StaticFigure extends StatelessWidget {
  const _StaticFigure({required this.figure, required this.maxHeight});

  final StudyFigure figure;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final FigureSanitizeResult sanitized = sanitizeFigureContent(
      figure.content,
      format: figure.format,
    );
    if (!sanitized.ok) {
      return _FigureProblem(
        message: context.l10n.figureUnavailable,
        icon: Icons.broken_image_outlined,
      );
    }
    final Map<String, String> vars = _figureColors(context);
    final String html = _substituteVariables(sanitized.html, vars);

    if (figure.format == 'html') {
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) =>
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: FittedBox(
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: _HtmlFigure(html: html, maxHeight: double.infinity),
                ),
              ),
            ),
      );
    }

    final List<String> documents = figureSvgDocuments(html);
    if (documents.isEmpty) {
      return _FigureProblem(
        message: context.l10n.figureUnavailable,
        icon: Icons.broken_image_outlined,
      );
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final String document in documents)
            _SvgDrawing(
              document: document,
              maxHeight: maxHeight / documents.length,
            ),
        ],
      ),
    );
  }
}

final RegExp _viewBoxPattern = RegExp(
  r'''viewBox\s*=\s*["']\s*([-\d.]+)[\s,]+([-\d.]+)[\s,]+([-\d.]+)[\s,]+([-\d.]+)''',
  caseSensitive: false,
);

/// SVG drawings carry Arabic text but flutter_svg lays every `<text>` run out
/// in the ambient [Directionality]. This renderer must stay LTR: laying the
/// graphic out right-to-left drops its text runs entirely. Mixed Arabic runs
/// still order correctly under an LTR base, and the figures avoid
/// `text-anchor` start/end, which this engine resolves from the left edge.
class _SvgDrawing extends StatelessWidget {
  const _SvgDrawing({required this.document, required this.maxHeight});

  final String document;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final RegExpMatch? box = _viewBoxPattern.firstMatch(document);
    final double width = double.tryParse(box?.group(3) ?? '') ?? 0;
    final double height = double.tryParse(box?.group(4) ?? '') ?? 0;
    final dom.Element svg = html_parser
        .parseFragment(document)
        .querySelector('svg')!;
    svg.attributes.putIfAbsent('font-family', () => AppType.uiFamily);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double naturalHeight = width > 0 && height > 0
            ? constraints.maxWidth * height / width
            : 200;
        return SizedBox(
          width: constraints.maxWidth,
          height: math.min(naturalHeight, maxHeight),
          child: SvgPicture.string(svg.outerHtml),
        );
      },
    );
  }
}

/// HTML figures may wrap their drawing in prose. The drawing is rendered by
/// flutter_svg and the remaining markup by the HTML renderer, without fetching
/// anything: the sanitiser already dropped every remote resource.
class _HtmlFigure extends StatelessWidget {
  const _HtmlFigure({required this.html, required this.maxHeight});

  final String html;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final dom.DocumentFragment fragment = html_parser.parseFragment(html);
    final List<String> drawings = figureSvgDocuments(html);
    for (final dom.Element svg in fragment.querySelectorAll('svg')) {
      svg.remove();
    }
    final String rest = fragment.outerHtml;
    final bool hasText = (fragment.text ?? '').trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (drawings.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final String document in drawings)
                  _SvgDrawing(
                    document: document,
                    maxHeight: maxHeight / drawings.length,
                  ),
              ],
            ),
          ),
        if (hasText)
          HtmlWidget(
            rest,
            textStyle: context.text.bodyMedium?.copyWith(
              color: AppColors.onSurfaceLight,
            ),
          ),
      ],
    );
  }
}

class _InteractiveFigure extends StatefulWidget {
  const _InteractiveFigure({required this.figure, required this.inline});

  final StudyFigure figure;
  final bool inline;

  @override
  State<_InteractiveFigure> createState() => _InteractiveFigureState();
}

class _InteractiveFigureState extends State<_InteractiveFigure> {
  WebViewController? _controller;
  bool _failed = false;

  bool get _supportsWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_supportsWebView) _boot();
  }

  Future<void> _boot() async {
    try {
      final WebViewController controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'BakirNative',
        onMessageReceived: (_) {},
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final Uri? uri = Uri.tryParse(request.url);
            return uri != null &&
                    (uri.scheme == 'about' || uri.scheme == 'data')
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
        ),
      );
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidWebViewController android =
            controller.platform as AndroidWebViewController;
        await android.setAllowFileAccess(false);
        await android.setAllowContentAccess(false);
        await android.setGeolocationEnabled(false);
        await android.setMediaPlaybackRequiresUserGesture(true);
        await android.setMixedContentMode(MixedContentMode.neverAllow);
        await android.setPaymentRequestEnabled(false);
      }
      if (!mounted) return;
      setState(() => _controller = controller);
      await controller.loadHtmlString(
        prepareActivityHtml(widget.figure.content),
        baseUrl: 'about:blank',
      );
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsWebView || _failed) {
      return _FigureProblem(
        message: context.l10n.figureInteractiveUnsupported,
        icon: Icons.touch_app_outlined,
      );
    }
    final WebViewController? controller = _controller;
    if (controller == null) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.input),
      child: SizedBox(
        height: widget.inline ? 280 : 420,
        child: WebViewWidget(controller: controller),
      ),
    );
  }
}

class _FigureProblem extends StatelessWidget {
  const _FigureProblem({required this.message, required this.icon, this.hint});

  final String message;
  final String? hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerLow,
        borderRadius: AppRadii.cardAll,
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 22, color: context.scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  message,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
                if (hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      hint!,
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant.withValues(
                          alpha: 0.75,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Diagrams keep paper-and-ink contrast independently of the surrounding theme.
Map<String, String> _figureColors(BuildContext context) => <String, String>{
  '--fig-ink': _hex(AppColors.onSurfaceLight),
  '--fig-bg': '#ffffff',
  '--fig-accent': _hex(AppColors.primaryLight),
  '--fig-land': _hex(AppColors.tertiaryLight),
  '--fig-water': _hex(AppColors.info),
};

String _hex(Color color) {
  final String value = color
      .toARGB32()
      .toRadixString(16)
      .padLeft(8, '0')
      .substring(2);
  return '#$value';
}

final RegExp _variableReference = RegExp(
  r'var\(\s*(--fig-[a-z]+)\s*(?:,[^)]*)?\)',
);

String _substituteVariables(String markup, Map<String, String> vars) {
  if (!markup.contains('--fig-')) return markup;
  return markup.replaceAllMapped(
    _variableReference,
    (Match match) => vars[match.group(1)] ?? '#000000',
  );
}

/// Text that may carry figure tokens. A plain value stays a single [Text] so
/// layout and selection behave exactly as before; a token splits the value into
/// text runs with the drawing between them.
class FigureRichText extends StatelessWidget {
  const FigureRichText(
    this.value, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final Object? value;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final String plain = richPlainText(value);
    if (!hasFigureToken(plain)) {
      return RichContentText(
        value,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final FigureTokenPart part in splitFigureTokens(plain))
          if (part.isFigure)
            StoredFigureView(figureKey: part.key!)
          else if (part.text.trim().isNotEmpty)
            ContentText(
              part.text.trim(),
              style: style,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: overflow,
            ),
      ],
    );
  }
}

/// A plain string that may carry figure tokens, for reading surfaces that use
/// [ContentText] rather than rich blocks (exam prompts, passages, model
/// answers). Without a token it is exactly the old widget.
class FigureContentText extends StatelessWidget {
  const FigureContentText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.textPadding = EdgeInsets.zero,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final EdgeInsetsGeometry textPadding;

  Widget _text(String value) => Padding(
    padding: textPadding,
    child: ContentText(
      value,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!hasFigureToken(text)) return _text(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final FigureTokenPart part in splitFigureTokens(text))
          if (part.isFigure)
            StoredFigureView(figureKey: part.key!)
          else if (part.text.trim().isNotEmpty)
            _text(part.text.trim()),
      ],
    );
  }
}
