/// Native sqlite executor, opened on a background isolate.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String cacheDatabaseFileName = 'mothakira.sqlite';

QueryExecutor openConnection() => LazyDatabase(() async {
  final Directory directory = await getApplicationDocumentsDirectory();
  final File file = File(p.join(directory.path, cacheDatabaseFileName));
  return NativeDatabase.createInBackground(file);
});
