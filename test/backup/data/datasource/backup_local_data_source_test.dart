import 'dart:io';

import 'package:hisaab/backup/data/datasource/backup_local_data_source.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/db/migrations/migrations.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/fixtures/backup/backup_rows.dart';
import '../../../helpers/test_database.dart';

/// [rows] of [table] as schema v10 shows them: the card check's columns are added, null (BR-27).
List<Map<String, Object?>> _withCardColumns(String table, List<Map<String, Object?>> rows) => switch (table) {
      Tables.transactions => rows
          .map((Map<String, Object?> row) => <String, Object?>{...row, TransactionColumns.cardPaidFull: null, TransactionColumns.cardOnTime: null})
          .toList(),
      Tables.recurring => rows
          .map((Map<String, Object?> row) => <String, Object?>{...row, RecurringColumns.cardLimitMinor: null, RecurringColumns.cardInterestBp: null})
          .toList(),
      _ => rows,
    };

void main() {
  late AppDatabase database;
  late SqfliteBackupLocalDataSource source;

  setUp(() async {
    database = await openTestDatabase();
    source = SqfliteBackupLocalDataSource(database: database, scratch: databaseFactoryFfi);
    await seedMoney(database.db);
  });

  group('SqfliteBackupLocalDataSource', () {
    group('dump', () {
      test('holds every table, including notes, inactive rules and created_at (NFR-5)', () async {
        final TableRows rows = await source.dump();

        expect(rows.keys, containsAll(<String>[Tables.categories, Tables.recurring, Tables.transactions, Tables.settings, Tables.recurringSkips]));
        expect(rows[Tables.recurring]!.map((Map<String, Object?> r) => r[RecurringColumns.active]), <int>[1, 0]);
        expect(rows[Tables.transactions]!.single[TransactionColumns.note], 'chai ☕ with Ravi');
        expect(rows[Tables.transactions]!.single[TransactionColumns.createdAt], '2026-11-05T09:30:00.000');
      });

      test('leaves out the settings that stay on this phone', () async {
        await source.writeSetting(SettingKeys.lastBackup, '2026-11-01');
        await source.writeSetting(SettingKeys.restoreSnapshot, '{}');
        await source.writeSetting(SettingKeys.restoredAt, '2026-11-01T10:00:00.000');

        final TableRows rows = await source.dump();

        expect(rows[Tables.settings]!.map((Map<String, Object?> r) => r[SettingsColumns.key]), isNot(contains(SettingKeys.lastBackup)));
        expect(rows[Tables.settings]!.map((Map<String, Object?> r) => r[SettingsColumns.key]), contains(SettingKeys.onboardingDone));
        expect(rows[Tables.settings]!.length, 3);
      });
    });

    test('a dump leaves out the started-fresh mark, which belongs to this phone (D249)', () async {
      await source.writeSetting(SettingKeys.startedFresh, '1');

      final TableRows rows = await source.dump();

      expect(rows[Tables.settings]!.map((Map<String, Object?> r) => r[SettingsColumns.key]), isNot(contains(SettingKeys.startedFresh)));
    });

    test('deleteDamagedCopy removes the database file set aside as damaged (D249)', () async {
      final Directory dir = await Directory.systemTemp.createTemp('hisaab_backup_damaged');
      addTearDown(() => dir.delete(recursive: true));
      final String path = p.join(dir.path, AppDatabase.fileName);
      File('$path.damaged').writeAsStringSync('damaged');
      final AppDatabase onDisk = (await AppDatabase.open(factory: databaseFactoryFfi, path: path, singleInstance: false).run())
          .getOrElse((Failure failure) => fail(failure.message));
      addTearDown(onDisk.close);

      await SqfliteBackupLocalDataSource(database: onDisk, scratch: databaseFactoryFfi).deleteDamagedCopy();

      expect(File('$path.damaged').existsSync(), isFalse);
    });

    group('replace', () {
      test('round-trips the data exactly (NFR-5)', () async {
        final TableRows before = await source.dump();
        await database.db.delete(Tables.transactions);

        await source.replace(before, const <String, String>{});

        expect(await source.dump(), before);
      });

      test('gives the space the old rows took back to the phone (restore, Delete everything; D249)', () async {
        final Batch batch = database.db.batch();
        for (int i = 0; i < 2000; i++) {
          batch.insert(Tables.settings, <String, Object?>{SettingsColumns.key: 'filler_$i', SettingsColumns.value: 'x' * 200});
        }
        await batch.commit(noResult: true);

        await source.replace(await source.fresh(), const <String, String>{});

        expect((await database.db.rawQuery('PRAGMA freelist_count')).single.values.single, 0);
      });

      test('writes the local settings alongside', () async {
        await source.replace(await source.dump(), const <String, String>{SettingKeys.lastBackup: '2026-11-06'});

        expect(await source.readSetting(SettingKeys.lastBackup), const Option<String>.of('2026-11-06'));
      });

      test('a row that breaks a foreign key changes nothing (E38)', () async {
        final TableRows before = await source.dump();
        final TableRows broken = <String, List<Map<String, Object?>>>{
          ...before,
          Tables.transactions: <Map<String, Object?>>[
            <String, Object?>{...before[Tables.transactions]!.single, TransactionColumns.categoryId: 999},
          ],
        };

        await expectLater(source.replace(broken, const <String, String>{}), throwsA(anything));

        expect(await source.dump(), before);
      });

      test('a table the app does not have changes nothing', () async {
        final TableRows before = await source.dump();

        await expectLater(
          source.replace(<String, List<Map<String, Object?>>>{
            ...before,
            'mystery': <Map<String, Object?>>[
              <String, Object?>{'id': 1},
            ],
          }, const <String, String>{}),
          throwsA(anything),
        );

        expect(await source.dump(), before);
      });
    });

    test('fresh is what a new install holds', () async {
      final AppDatabase another = await openTestDatabase();

      final TableRows fresh = await source.fresh();

      expect(fresh, await SqfliteBackupLocalDataSource(database: another, scratch: databaseFactoryFfi).dump());
      expect(fresh[Tables.transactions], isEmpty);
      expect(fresh[Tables.categories], isNotEmpty);
    });

    group('upgrade', () {
      test('brings v1 rows up to the current schema', () async {
        final Database v1 = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false, version: 1, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 1)),
        );
        addTearDown(v1.close);
        await seedMoney(v1);
        final TableRows old = await SqfliteBackupLocalDataSource(database: database, scratch: databaseFactoryFfi).dumpOf(v1);

        final TableRows upgraded = await source.upgrade(1, old);

        expect(upgraded.keys, contains(Tables.recurringSkips));
        expect(upgraded[Tables.recurring]!.first[RecurringColumns.amountMode], AmountModeValues.fixed);
        expect(upgraded[Tables.transactions]!.single[TransactionColumns.note], 'chai ☕ with Ravi');
      });

      test('current rows come back unchanged', () async {
        final TableRows rows = await source.dump();

        expect(await source.upgrade(AppDatabase.schemaVersion, rows), rows);
      });

      test('a v7 backup upgrades to empty people, entry_shares and paybacks and keeps every row (E184)', () async {
        final Database v7 = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false, version: 7, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 7)),
        );
        addTearDown(v7.close);
        await seedMoney(v7);
        final TableRows old = await source.dumpOf(v7);
        expect(old.keys, isNot(contains(Tables.people)));

        final TableRows upgraded = await source.upgrade(7, old);

        expect(upgraded[Tables.people], isEmpty);
        expect(upgraded[Tables.entryShares], isEmpty);
        expect(upgraded[Tables.paybacks], isEmpty);
        for (final MapEntry<String, List<Map<String, Object?>>> table in old.entries) {
          expect(upgraded[table.key], _withCardColumns(table.key, table.value), reason: table.key);
        }
      });

      test('a v8 backup comes back with every row unchanged (indexes only in v9, D249)', () async {
        final Database v8 = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false, version: 8, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 8)),
        );
        addTearDown(v8.close);
        await seedMoney(v8);
        final TableRows old = await source.dumpOf(v8);

        expect(
          await source.upgrade(8, old),
          old.map((String table, List<Map<String, Object?>> rows) => MapEntry<String, List<Map<String, Object?>>>(table, _withCardColumns(table, rows))),
        );
      });

      test('a column the schema does not have throws', () async {
        final TableRows rows = await source.dump();

        await expectLater(
          source.upgrade(AppDatabase.schemaVersion, <String, List<Map<String, Object?>>>{
            ...rows,
            Tables.settings: <Map<String, Object?>>[
              <String, Object?>{'key': 'x', 'colour': 'red'},
            ],
          }),
          throwsA(anything),
        );
      });
    });

    group('suggestion_state (BR-16, BR-17)', () {
      const Map<String, Object?> quiet = <String, Object?>{
        SuggestionStateColumns.categoryId: 1,
        SuggestionStateColumns.quietOn: '2026-11-05',
        SuggestionStateColumns.restUntil: '2026-12-05',
        SuggestionStateColumns.forgottenAt: '2026-11-05T09:30:00.000',
        SuggestionStateColumns.askedOn: null,
      };

      test('dump carries suggestion_state', () async {
        await database.db.insert(Tables.suggestionState, quiet);

        expect((await source.dump())[Tables.suggestionState], <Map<String, Object?>>[quiet]);
      });

      test('a v3 backup upgrades to an empty suggestion_state', () async {
        final Database v3 = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false, version: 3, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 3)),
        );
        addTearDown(v3.close);
        await seedMoney(v3);
        final TableRows old = await source.dumpOf(v3);
        expect(old.keys, isNot(contains(Tables.suggestionState)));

        final TableRows upgraded = await source.upgrade(3, old);

        expect(upgraded[Tables.suggestionState], isEmpty);
        expect(upgraded[Tables.transactions]!.single[TransactionColumns.note], 'chai ☕ with Ravi');
      });

      test('asked_on survives a dump and replace, and wipe clears it (BR-16, D172)', () async {
        const Map<String, Object?> asked = <String, Object?>{
          SuggestionStateColumns.categoryId: 1,
          SuggestionStateColumns.quietOn: null,
          SuggestionStateColumns.restUntil: null,
          SuggestionStateColumns.forgottenAt: null,
          SuggestionStateColumns.askedOn: '2026-11-13',
        };
        await database.db.insert(Tables.suggestionState, asked);
        final TableRows before = await source.dump();

        await source.replace(await source.fresh(), const <String, String>{});
        expect((await source.dump())[Tables.suggestionState], isEmpty);
        await source.replace(before, const <String, String>{});

        expect((await source.dump())[Tables.suggestionState], <Map<String, Object?>>[asked]);
      });

      test('fresh has no suggestion_state rows', () async {
        expect((await source.fresh())[Tables.suggestionState], isEmpty);
      });

      for (final bool stateFirst in <bool>[true, false]) {
        test('replace puts suggestion_state rows back when its table comes ${stateFirst ? 'first' : 'last'} in the file', () async {
          await database.db.insert(Tables.suggestionState, quiet);
          final TableRows before = await source.dump();
          final TableRows others = <String, List<Map<String, Object?>>>{...before}..remove(Tables.suggestionState);
          final TableRows state = <String, List<Map<String, Object?>>>{Tables.suggestionState: before[Tables.suggestionState]!};
          await database.db.delete(Tables.suggestionState);

          await source.replace(
            stateFirst ? <String, List<Map<String, Object?>>>{...state, ...others} : <String, List<Map<String, Object?>>>{...others, ...state},
            const <String, String>{},
          );

          expect((await source.dump())[Tables.suggestionState], <Map<String, Object?>>[quiet]);
          expect(await source.dump(), before);
        });
      }
    });

    group('settings and counts', () {
      test('reads, writes and removes settings', () async {
        expect(await source.readSetting(SettingKeys.lastBackup), const Option<String>.none());

        await source.writeSetting(SettingKeys.lastBackup, '2026-11-05');
        await source.writeSetting(SettingKeys.lastBackup, '2026-11-06');
        expect(await source.readSetting(SettingKeys.lastBackup), const Option<String>.of('2026-11-06'));

        await source.removeSettings(<String>{SettingKeys.lastBackup});
        expect(await source.readSetting(SettingKeys.lastBackup), const Option<String>.none());
      });

      test('counts entries, and those created after an instant (E42)', () async {
        expect(await source.entryCount(), 1);
        expect(await source.entriesCreatedAfter('2026-11-05T09:00:00.000'), 1);
        expect(await source.entriesCreatedAfter('2026-11-05T09:30:00.000'), 0);
      });
    });
  });
}

extension on SqfliteBackupLocalDataSource {
  /// Dumps any database the same way, for building old-version fixtures.
  Future<TableRows> dumpOf(Database db) async {
    final List<Map<String, Object?>> names = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );
    final List<String> tables = names.map((Map<String, Object?> r) => r['name']).whereType<String>().toList();
    return <String, List<Map<String, Object?>>>{
      for (final String table in tables) table: await db.query(table, orderBy: 'rowid'),
    };
  }
}
