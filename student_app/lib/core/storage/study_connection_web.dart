/// Web sqlite executor for the durable study database. The name is deliberately
/// different from the cache database so browser storage eviction of one does not
/// target the other.
library;

import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

const String studyDatabaseWebName = 'mothakira_study';

QueryExecutor openStudyConnection() => DatabaseConnection.delayed(
  Future<DatabaseConnection>(() async {
    final WasmDatabaseResult result = await WasmDatabase.open(
      databaseName: studyDatabaseWebName,
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  }),
);
