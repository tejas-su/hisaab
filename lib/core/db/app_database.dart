import 'package:fpdart/fpdart.dart';
import 'package:sqflite/sqflite.dart';

import '../errors/failure.dart';
import '../logging/app_logger.dart';
import 'migrations/migrations.dart';

/// The app's single SQLite database, opened once at start-up and injected into data sources.
final class AppDatabase {
  AppDatabase._(this.db, this.factory);

  /// File name inside the platform databases directory.
  static const String fileName = 'hisaab.db';

  /// What `PRAGMA auto_vacuum` reads once freed pages can be given back on request.
  static const int _incrementalVacuum = 2;

  /// Current schema version: one per entry in [migrations].
  static int get schemaVersion => migrations.length;

  /// The open connection; only data sources may use it.
  final Database db;

  /// The factory that opened [db]; the backup feature opens its in-memory scratch databases with
  /// it, so tests on `sqflite_common_ffi` get ffi scratch databases too (D139).
  final DatabaseFactory factory;

  /// Opens (creating or upgrading as needed) the database at [path] through [factory], then tidies it (D249).
  ///
  /// Returns [Right] with the open database, or [Left] with [DatabaseFailure] if the file
  /// can't be opened or a migration fails. Every migration step runs inside sqflite's open
  /// transaction, so a failed upgrade leaves the previous version intact; downgrades are
  /// refused rather than wiping data. Tidying gives pages freed by deletes back to the phone
  /// and refreshes the query planner's statistics; if it fails the database still opens.
  /// Pass `singleInstance: false` in tests that open several in-memory databases.
  static TaskEither<Failure, AppDatabase> open({
    required DatabaseFactory factory,
    required String path,
    bool singleInstance = true,
  }) =>
      TaskEither<Failure, AppDatabase>.tryCatch(
        () async => AppDatabase._(
          await factory.openDatabase(path, options: _options(singleInstance: singleInstance)),
          factory,
        ),
        (Object error, StackTrace _) => DatabaseFailure(error),
      );

  static OpenDatabaseOptions _options({required bool singleInstance}) => OpenDatabaseOptions(
        version: schemaVersion,
        singleInstance: singleInstance,
        onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (Database db, int version) => runMigrations(db, from: 0, to: version),
        onUpgrade: (Database db, int oldVersion, int newVersion) =>
            runMigrations(db, from: oldVersion, to: newVersion),
        onOpen: _tidy,
      );

  // why: a failed tidy (a full phone has no room for VACUUM's copy, or another connection holds a lock) only
  // costs space; it must never stop the app from opening, so the error is logged and dropped.
  static Future<void> _tidy(Database db) async {
    try {
      await _allowGivingBackSpace(db);
      await _releaseFreePages(db);
      // why: 0x10002 also analyses tables this new connection hasn't queried yet (SQLite 3.46+); older
      // SQLite on the phone ignores the flag, or the whole pragma before 3.18, so it is never an error.
      await db.rawQuery('PRAGMA optimize=0x10002');
    } on Object catch (error, stackTrace) {
      AppLogger.recordError(error, stackTrace, tag: 'db.tidy_failed');
    }
  }

  // why: SQLite only gives pages back once auto_vacuum is on, and switching it on for a database that
  // already has tables takes one VACUUM; it runs once, on the first open after the update.
  static Future<void> _allowGivingBackSpace(Database db) async {
    final Object? mode = (await db.rawQuery('PRAGMA auto_vacuum')).single.values.single;
    if (mode == _incrementalVacuum) {
      return;
    }
    await db.execute('PRAGMA auto_vacuum = INCREMENTAL');
    await db.execute('VACUUM');
  }

  // why: rawQuery, not execute: the pragma steps once per page freed, and Android's execSQL refuses a
  // pragma that returns rows.
  static Future<void> _releaseFreePages(DatabaseExecutor db) => db.rawQuery('PRAGMA incremental_vacuum');

  /// Gives the pages that deleted rows left behind back to the phone, so other apps can use the space (D249).
  ///
  /// For after a large delete, such as a restore or *Delete everything*. Completes once the file has
  /// shrunk; a failure (another connection holding a lock) is logged and never thrown, since only
  /// space is lost.
  Future<void> giveBackFreeSpace() async {
    try {
      await _releaseFreePages(db);
    } on Object catch (error, stackTrace) {
      AppLogger.recordError(error, stackTrace, tag: 'db.give_back_failed');
    }
  }

  /// Closes the connection.
  Future<void> close() => db.close();
}
