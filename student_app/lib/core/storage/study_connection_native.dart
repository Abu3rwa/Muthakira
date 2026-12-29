/// Native sqlite executor for the durable study database, opened on a
/// background isolate under its own file name so no cache wipe can reach it.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String studyDatabaseFileName = 'mothakira_study.sqlite';

QueryExecutor openStudyConnection() => LazyDatabase(() async {
  final Directory directory = await getApplicationDocumentsDirectory();
  final File file = File(p.join(directory.path, studyDatabaseFileName));
  return NativeDatabase.createInBackground(file);
});
