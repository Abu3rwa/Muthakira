/// Opaque local identifiers.
library;

import 'dart:math';

final Random _secureRandom = Random.secure();

/// 128 random bits as lowercase hex. Used for locally created rows and for the
/// client operation keys that make a paid AI request replay-safe.
String newOpaqueId() {
  final List<int> bytes = List<int>.generate(
    16,
    (_) => _secureRandom.nextInt(256),
    growable: false,
  );
  final StringBuffer out = StringBuffer();
  for (final int byte in bytes) {
    out.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return out.toString();
}
