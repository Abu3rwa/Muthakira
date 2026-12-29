/// The illustrated backdrop of the card round: a full-bleed meadow scene
/// washed with the page surface so the cards, progress chips and app bar stay
/// legible over it in both themes.
library;

import 'package:flutter/material.dart';

class StudyBackdrop extends StatelessWidget {
  const StudyBackdrop({super.key});

  static const String asset = 'assets/images/study_meadow.webp';

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = scheme.brightness == Brightness.dark;
    final Color wash = scheme.surface;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            // The round must never depend on the art loading: a soft page
            // gradient keeps every surface readable if the asset is missing.
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stack) =>
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: dark
                              ? <Color>[scheme.surface, scheme.surfaceContainer]
                              : <Color>[
                                  const Color(0xFFEAF4E3),
                                  const Color(0xFFF7F1E6),
                                ],
                        ),
                      ),
                    ),
          ),
          if (dark) ColoredBox(color: wash.withValues(alpha: 0.45)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const <double>[0, 0.24, 0.6, 1],
                colors: dark
                    ? <Color>[
                        wash.withValues(alpha: 0.80),
                        wash.withValues(alpha: 0.55),
                        wash.withValues(alpha: 0.50),
                        wash.withValues(alpha: 0.82),
                      ]
                    : <Color>[
                        wash.withValues(alpha: 0.62),
                        wash.withValues(alpha: 0.14),
                        wash.withValues(alpha: 0.04),
                        wash.withValues(alpha: 0.68),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
