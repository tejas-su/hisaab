import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/db/migrations/migration_009_query_indexes.dart';
import 'package:hisaab/core/db/migrations/migrations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  sqfliteFfiInit();

  Future<Database> v8() => databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false, version: 8, onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 8)),
      );

  Future<String> planOf(Database db, String sql, List<Object?> arguments) async =>
      (await db.rawQuery('EXPLAIN QUERY PLAN $sql', arguments)).map((Map<String, Object?> row) => row['detail']).join(' | ');

  group('migration 009 (D249)', () {
    test('adds the kind, created_at and payback date indexes to a v8 database', () async {
      final Database db = await v8();
      addTearDown(db.close);

      await migration009QueryIndexes(db);

      final List<Map<String, Object?>> indexes = await db.rawQuery("SELECT name, tbl_name FROM sqlite_master WHERE type = 'index'");
      expect(
        indexes.map((Map<String, Object?> row) => '${row['tbl_name']}.${row['name']}'),
        containsAll(<String>[
          '${Tables.transactions}.ix_transactions_kind',
          '${Tables.transactions}.ix_transactions_created_at',
          '${Tables.paybacks}.ix_paybacks_date',
        ]),
      );
    });

    test('keeps every row of a v8 database', () async {
      final Database db = await v8();
      addTearDown(db.close);
      await db.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: 5000,
        TransactionColumns.kind: EntryKindValues.spent,
        TransactionColumns.categoryId: 1,
        TransactionColumns.date: '2026-12-02',
        TransactionColumns.createdAt: '2026-12-02T09:00:00.000',
      });

      await migration009QueryIndexes(db);

      expect(await db.query(Tables.transactions), hasLength(1));
    });

    test('the schema is at version 9', () async {
      final Database db = (await openTestDatabase()).db;

      expect(migrations, hasLength(10));
      expect(AppDatabase.schemaVersion, 10);
      expect((await db.rawQuery('PRAGMA user_version')).single.values.single, 10);
    });

    group('query plans: no read of the whole table', () {
      late Database db;

      setUp(() async {
        db = (await openTestDatabase()).db;
      });

      test('totals by kind search the kind index (savingTotals, savedTotal, anyGot)', () async {
        final String plan = await planOf(
          db,
          'SELECT SUM(${TransactionColumns.amountMinor}) FROM ${Tables.transactions} WHERE ${TransactionColumns.kind} = ?',
          <Object?>[EntryKindValues.saved],
        );

        expect(plan, contains('USING INDEX ix_transactions_kind'));
      });

      test('the first entry made searches the created_at index', () async {
        final String plan = await planOf(db, 'SELECT MIN(${TransactionColumns.createdAt}) FROM ${Tables.transactions}', const <Object?>[]);

        expect(plan, contains('ix_transactions_created_at'));
      });

      test('paybacks in a cycle search the payback date index', () async {
        final String plan = await planOf(
          db,
          'SELECT ${PaybackColumns.amountMinor} FROM ${Tables.paybacks} WHERE ${PaybackColumns.date} BETWEEN ? AND ?',
          <Object?>['2026-11-01', '2026-11-30'],
        );

        expect(plan, contains('USING INDEX ix_paybacks_date'));
      });
    });
  });
}
