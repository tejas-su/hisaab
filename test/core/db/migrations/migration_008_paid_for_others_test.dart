import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/db/migrations/migration_008_paid_for_others.dart';
import 'package:hisaab/core/db/migrations/migrations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  sqfliteFfiInit();

  Future<Database> v7() => databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false, version: 7, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 7)),
      );

  Map<String, Object?> person(String name) => <String, Object?>{PeopleColumns.name: name, PeopleColumns.lastUsedAt: '2026-11-27T09:00:00.000'};

  group('migration 008 (BR-25, D225 to D232)', () {
    test('adds people, entry_shares and paybacks to a v7 database', () async {
      final Database db = await v7();
      addTearDown(db.close);

      await migration008PaidForOthers(db);

      final List<Map<String, Object?>> tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'");
      expect(
        tables.map((Map<String, Object?> t) => t['name']),
        containsAll(<String>[Tables.people, Tables.entryShares, Tables.paybacks]),
      );
    });

    test('the schema is at version 8', () async {
      final Database db = (await openTestDatabase()).db;

      expect(migrations, hasLength(10));
      expect(AppDatabase.schemaVersion, 10);
      expect((await db.rawQuery('PRAGMA user_version')).single.values.single, 10);
    });

    group('constraints', () {
      late Database db;

      setUp(() async {
        db = (await openTestDatabase()).db;
      });

      test('a name is unique ignoring case', () async {
        await db.insert(Tables.people, person('Rahul'));

        await expectLater(db.insert(Tables.people, person('rahul')), throwsA(isA<DatabaseException>()));
      });

      test('a name of 20 characters is stored and 21 or none is refused (E185)', () async {
        await db.insert(Tables.people, person('a' * 20));

        await expectLater(db.insert(Tables.people, person('b' * 21)), throwsA(isA<DatabaseException>()));
        await expectLater(db.insert(Tables.people, person('')), throwsA(isA<DatabaseException>()));
      });

      test('a share of 0 is refused', () async {
        await expectLater(
          db.insert(Tables.entryShares, <String, Object?>{EntryShareColumns.entryId: 1, EntryShareColumns.personId: 1, EntryShareColumns.amountMinor: 0}),
          throwsA(isA<DatabaseException>()),
        );
      });

      test('a person has one share per entry', () async {
        const Map<String, Object?> share = <String, Object?>{EntryShareColumns.entryId: 1, EntryShareColumns.personId: 1, EntryShareColumns.amountMinor: 60000};
        await db.insert(Tables.entryShares, share);

        await expectLater(db.insert(Tables.entryShares, share), throwsA(isA<DatabaseException>()));
        await db.insert(Tables.entryShares, <String, Object?>{...share, EntryShareColumns.personId: 2});
      });

      test('a payback of 0 is refused', () async {
        await expectLater(
          db.insert(Tables.paybacks, <String, Object?>{
            PaybackColumns.personId: 1,
            PaybackColumns.amountMinor: 0,
            PaybackColumns.date: '2026-11-27',
            PaybackColumns.createdAt: '2026-11-27T09:00:00.000',
          }),
          throwsA(isA<DatabaseException>()),
        );
      });
    });
  });
}
