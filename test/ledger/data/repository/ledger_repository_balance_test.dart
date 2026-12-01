import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/datasource/entries_local_data_source.dart';
import 'package:hisaab/ledger/domain/entities/category.dart';
import 'package:hisaab/ledger/data/repository/ledger_repository_impl.dart';

import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late LedgerRepositoryImpl repository;

  setUp(() async {
    database = await openTestDatabase();
    repository = LedgerRepositoryImpl(
      entries: SqfliteEntriesLocalDataSource(database),
      clock: FakeClock(DateTime(2026, 10, 26, 10, 30)),
    );
    addTearDown(repository.dispose);
  });

  Future<void> entry(String kind, int rupees, String date, {int categoryId = 1}) => database.db.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: rupees * 100,
        TransactionColumns.currency: 'INR',
        TransactionColumns.kind: kind,
        TransactionColumns.categoryId: categoryId,
        TransactionColumns.date: date,
        TransactionColumns.createdAt: '${date}T09:00:00.000',
      });

  Money right(Either<Failure, Money> result) => result.getOrElse((Failure f) => fail(f.message));

  test('balanceBetween counts got, spent, saved and paybacks, ignores used and card paid, and is half-open (BR-26)', () async {
    final List<Map<String, Object?>> hidden = await database.db.query(
      Tables.categories,
      columns: <String>[CategoryColumns.id],
      where: '${CategoryColumns.key} = ?',
      whereArgs: <Object?>[CategoryKeys.notLoggedIn],
    );
    final int notLogged = hidden.single[CategoryColumns.id]! as int;
    await entry(EntryKindValues.got, 45000, '2026-09-01');
    await entry(EntryKindValues.got, 500, '2026-09-15', categoryId: notLogged);
    await entry(EntryKindValues.spent, 1200, '2026-09-05');
    await entry(EntryKindValues.spent, 300, '2026-09-06');
    await entry(EntryKindValues.saved, 1000, '2026-09-07');
    await entry(EntryKindValues.used, 2000, '2026-09-08');
    await entry(EntryKindValues.cardPaid, 5000, '2026-09-09');
    await entry(EntryKindValues.spent, 999, '2026-10-01');
    await entry(EntryKindValues.got, 7, '2026-08-31');
    final int person = await database.db.insert(Tables.people, <String, Object?>{
      PeopleColumns.name: 'Asha',
      PeopleColumns.lastUsedAt: '2026-09-10T09:00:00.000',
    });
    await database.db.insert(Tables.paybacks, <String, Object?>{
      PaybackColumns.personId: person,
      PaybackColumns.amountMinor: 15000,
      PaybackColumns.date: '2026-09-10',
      PaybackColumns.createdAt: '2026-09-10T09:00:00.000',
    });

    const CalendarDate from = CalendarDate(2026, 9, 1);
    expect(right(await repository.balanceBetween(from, const CalendarDate(2026, 10, 1)).run()), Money.fromMajor(43150));
    expect(right(await repository.balanceBetween(from, from).run()), Money.zero);
  });
}
