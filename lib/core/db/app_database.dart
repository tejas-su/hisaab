import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:sqflite/sqflite.dart';

import '../errors/failure.dart';
import '../logging/app_logger.dart';
import 'db_schema.dart';
import 'migrations/migrations.dart';

/// The app's single SQLite database, opened once at start-up and injected into data sources.
final class AppDatabase {
  AppDatabase._(this.db, this.factory, this._path);

  /// File name inside the platform databases directory.
  static const String fileName = 'hisaab.db';

  /// What `PRAGMA auto_vacuum` reads once freed pages can be given back on request.
  static const int _incrementalVacuum = 2;

  /// SQLite's primary result codes for a damaged file: `SQLITE_CORRUPT` and `SQLITE_NOTADB`.
  static const Set<int> _damageCodes = <int>{11, 26};

  /// Added to the file name of a damaged database when it is set aside.
  static const String _damagedSuffix = '.damaged';

  /// Current schema version: one per entry in [migrations].
  static int get schemaVersion => migrations.length;

  /// The open connection; only data sources may use it.
  final Database db;

  /// The factory that opened [db]; the backup feature opens its in-memory scratch databases with
  /// it, so tests on `sqflite_common_ffi` get ffi scratch databases too (D139).
  final DatabaseFactory factory;

  final String _path;

  /// Opens (creating or upgrading as needed) the database at [path] through [factory], then tidies it (D249).
  ///
  /// Returns [Right] with the open database, or [Left] with [DatabaseFailure] if the file
  /// can't be opened or a migration fails. Every migration step runs inside sqflite's open
  /// transaction, so a failed upgrade leaves the previous version intact; downgrades are
  /// refused rather than wiping data. A file SQLite reports as damaged (it can't be read, or
  /// fails `quick_check`) is set aside beside it and a fresh database opens in its place, marked
  /// with [SettingKeys.startedFresh] so onboarding offers a restore; any other failure leaves the
  /// file untouched. Tidying gives pages freed by deletes back to the phone and refreshes the
  /// query planner's statistics; if it fails the database still opens.
  /// Pass `singleInstance: false` in tests that open several in-memory databases.
  static TaskEither<Failure, AppDatabase> open({
    required DatabaseFactory factory,
    required String path,
    bool singleInstance = true,
  }) =>
      TaskEither<Failure, AppDatabase>.tryCatch(
        () => _openReadable(factory, path, _options(singleInstance: singleInstance)),
        (Object error, StackTrace _) => DatabaseFailure(error),
      );

  static Future<AppDatabase> _openReadable(DatabaseFactory factory, String path, OpenDatabaseOptions options) async {
    final Option<Database> readable = await _openIfReadable(factory, path, options);
    final Database db = await readable.match(() => _startFresh(factory, path, options), (Database db) async => db);
    await _tidy(db);
    return AppDatabase._(db, factory, path);
  }

  /// The opened database, or [None] when SQLite reports the file as damaged; other errors are thrown.
  static Future<Option<Database>> _openIfReadable(DatabaseFactory factory, String path, OpenDatabaseOptions options) async {
    Database? db;
    try {
      db = await factory.openDatabase(path, options: options);
      if (await _passesQuickCheck(db)) {
        return Option<Database>.of(db);
      }
    } on DatabaseException catch (error) {
      await db?.close();
      if (!_isDamage(error)) {
        rethrow;
      }
      return const Option<Database>.none();
    }
    await db.close();
    return const Option<Database>.none();
  }

  // why: extended result codes (Android, ffi) carry the primary code in their low byte.
  static bool _isDamage(DatabaseException error) => _damageCodes.contains((error.getResultCode() ?? 0) & 0xFF);

  // why: (1) stops at the first problem; a healthy file answers with the single row "ok".
  static Future<bool> _passesQuickCheck(Database db) async {
    final List<Map<String, Object?>> rows = await db.rawQuery('PRAGMA quick_check(1)');
    return rows.length == 1 && rows.single.values.single == 'ok';
  }

  static Future<Database> _startFresh(DatabaseFactory factory, String path, OpenDatabaseOptions options) async {
    await _setAside(path);
    final Database db = await factory.openDatabase(path, options: options);
    await db.insert(Tables.settings, <String, Object?>{SettingsColumns.key: SettingKeys.startedFresh, SettingsColumns.value: '1'});
    AppLogger.log(tag: 'db.damaged_set_aside');
    return db;
  }

  // why: only the database file moves. SQLite deletes a journal it can't use when the open fails, and the app's
  // rollback journal is gone once a connection that opened closes, so nothing else is left beside it.
  static Future<void> _setAside(String path) async {
    await _deleteDamagedCopyOf(path);
    await File(path).rename('$path$_damagedSuffix');
  }

  static Future<void> _deleteDamagedCopyOf(String path) async {
    final File copy = File('$path$_damagedSuffix');
    if (copy.existsSync()) {
      await copy.delete();
    }
  }

  static OpenDatabaseOptions _options({required bool singleInstance}) => OpenDatabaseOptions(
        version: schemaVersion,
        singleInstance: singleInstance,
        onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (Database db, int version) => runMigrations(db, from: 0, to: version),
        onUpgrade: (Database db, int oldVersion, int newVersion) =>
            runMigrations(db, from: oldVersion, to: newVersion),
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

  /// Deletes the damaged database file set aside by [open], if there is one, so *Delete everything* keeps no copy (D249).
  ///
  /// Completes once the file is gone; throws a [FileSystemException] if it can't be deleted.
  Future<void> deleteDamagedCopy() => _deleteDamagedCopyOf(_path);

  /// Closes the connection.
  Future<void> close() => db.close();
}
