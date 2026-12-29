/// The wooden plank a row of books stands on.
library;

import 'package:flutter/material.dart';

import '../../core/theme/manuscript.dart';

class ShelfPlank extends StatelessWidget {
  const ShelfPlank({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 7,
      decoration: BoxDecoration(
        color: context.manuscript.shelf,
        borderRadius: BorderRadius.circular(3),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x402E1A24),
            blurRadius: 6,
            offset: Offset(0, 4),
            spreadRadius: -2,
          ),
        ],
      ),
    );
  }
}
