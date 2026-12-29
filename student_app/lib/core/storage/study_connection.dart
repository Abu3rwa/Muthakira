/// Picks the durable study sqlite executor for the current platform.
library;

export 'study_connection_native.dart'
    if (dart.library.js_interop) 'study_connection_web.dart';
