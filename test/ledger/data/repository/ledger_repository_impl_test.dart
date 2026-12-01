import 'package:hisaab/ledger/domain/entities/saving_totals.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/datasource/entries_local_data_source.dart';
import 'package:hisaab/ledger/data/repository/ledger_repository_impl.dart';
import 'package:hisaab/ledger/domain/entities/entry.dart';
import 'package:hisaab/ledger/domain/entities/entry_draft.dart';
import 'package:hisaab/ledger/domain/entities/entry_kind.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/paid_back.dart';
import 'package:hisaab/ledger/domain/entities/saved_total.dart';
import 'package:hisaab/ledger/domain/failures/ledger_failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/test_database.dart';

const CalendarDate _today = CalendarDate(2026, 10, 26);

EntryDraft _draft({int rupees = 60, CalendarDate date = _today, String? note = 'Chai'}) =>
    EntryDraft(amount: Money.fromMajor(rupees), kind: EntryKind.spent, categoryId: 1, date: date, note: note);

T _right<T>(Either<Failure, T> result) => result.getOrElse((Failure f) => fail(f.message));

void main() {
  late AppDatabase database;
  late LedgerRepositoryImpl repository;
  late List<void> changes;

  setUp(() async {
    database = await openTestDatabase();
    repository = LedgerRepositoryImpl(
      entries: SqfliteEntriesLocalDataSource(database),
      clock: FakeClock(DateTime(2026, 10, 26, 10, 30)),
    );
    changes = <void>[];
    repository.changes.listen(changes.add);
    addTearDown(repository.dispose);
  });

  group('LedgerRepositoryImpl.addForRule (D123)', () {
    Future<int> rule() => database.db.insert(Tables.recurring, <String, Object?>{
          RecurringColumns.label: 'Electricity',
          RecurringColumns.amountMinor: 120000,
          RecurringColumns.currency: 'INR',
          RecurringColumns.kind: 'out',
          RecurringColumns.categoryId: 5,
          RecurringColumns.frequency: 'monthly',
          RecurringColumns.anchorDate: '2026-10-20',
          RecurringColumns.lastDayOfMonth: 0,
          RecurringColumns.nextDue: '2026-10-20',
          RecurringColumns.active: 1,
          RecurringColumns.isIncomeSource: 0,
          RecurringColumns.amountMode: 'varies',
        });

    test('adds an entry linked to its rule and notifies', () async {
      final int id = await rule();
      final Entry entry = _right(await repository.addForRule(_draft(rupees: 1460, note: null), recurringId: id).run());
      await Future<void>.delayed(Duration.zero);
      expect(entry.recurringId, id);
      expect(entry.amount, Money.fromMajor(1460));
      expect(changes, hasLength(1));
    });

    test('a second entry for the same rule and date is DatabaseFailure', () async {
      final int id = await rule();
      _right(await repository.addForRule(_draft(note: null), recurringId: id).run());
      expect((await repository.addForRule(_draft(note: null), recurringId: id).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('LedgerRepositoryImpl.anyGot', () {
    EntryDraft got(CalendarDate date) => EntryDraft(amount: Money.fromMajor(500), kind: EntryKind.got, categoryId: 9, date: date);

    test('is false on an empty ledger and with only spends', () async {
      expect(_right(await repository.anyGot().run()), isFalse);
      _right(await repository.add(_draft()).run());
      expect(_right(await repository.anyGot().run()), isFalse);
    });

    test('is true with a Got on any day, however old', () async {
      _right(await repository.add(got(const CalendarDate(2019, 3, 1))).run());
      expect(_right(await repository.anyGot().run()), isTrue);
    });

    test('returns DatabaseFailure when the database is closed', () async {
      await database.close();
      expect((await repository.anyGot().run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('LedgerRepositoryImpl.savedTotal (D120)', () {
    EntryDraft saved(int rupees, CalendarDate date) =>
        EntryDraft(amount: Money.fromMajor(rupees), kind: EntryKind.saved, categoryId: 11, date: date);

    test('savedTotal sums Saved entries and dates the first', () async {
      _right(await repository.add(saved(5000, const CalendarDate(2026, 10, 10))).run());
      _right(await repository.add(saved(500, _today)).run());
      _right(await repository.add(_draft(rupees: 420)).run());
      expect(
        _right(await repository.savedTotal().run()),
        Option<SavedTotal>.of(SavedTotal(total: Money.fromMajor(5500), since: const CalendarDate(2026, 10, 10))),
      );
    });

    test('savedTotal is none with no saves', () async {
      _right(await repository.add(_draft(rupees: 420)).run());
      expect(_right(await repository.savedTotal().run()), const Option<SavedTotal>.none());
    });

    test('savedTotal returns DatabaseFailure when the database is closed', () async {
      await database.close();
      expect((await repository.savedTotal().run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('LedgerRepositoryImpl', () {
    test('adds an entry and reads it back', () async {
      final Entry saved = _right(await repository.add(_draft()).run());
      expect(saved.note, 'Chai');
      expect(_right(await repository.entriesBetween(_today, _today).run()), <Entry>[saved]);
    });

    test('lists a range newest first and excludes dates outside it', () async {
      final Entry older = _right(await repository.add(_draft(date: _today.addDays(-1))).run());
      final Entry newer = _right(await repository.add(_draft()).run());
      _right(await repository.add(_draft(date: _today.addDays(-40))).run());
      expect(_right(await repository.entriesBetween(_today.addDays(-7), _today).run()), <Entry>[newer, older]);
    });

    test('notifies listeners after every write (BR-10)', () async {
      final Entry saved = _right(await repository.add(_draft()).run());
      _right(await repository.replace(saved.id, _draft(rupees: 80)).run());
      _right(await repository.delete(saved.id).run());
      _right(await repository.restore(saved).run());
      await pumpEventQueue();
      expect(changes, hasLength(4));
    });

    test('replace keeps the id and the recurring link', () async {
      final int id = await database.db.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: 820000,
        TransactionColumns.kind: EntryKindValues.spent,
        TransactionColumns.categoryId: 7,
        TransactionColumns.date: '2026-10-05',
        TransactionColumns.recurringId: null,
        TransactionColumns.createdAt: '2026-10-05T00:00:00',
      });
      final Entry replaced = _right(await repository.replace(id, _draft(rupees: 8500, note: null)).run());
      expect((replaced.id, replaced.amount, replaced.note), (id, Money.fromMajor(8500), null));
    });

    test('replace and delete return EntryNotFoundFailure for a missing id', () async {
      expect((await repository.replace(404, _draft()).run()).getLeft().toNullable(), isA<EntryNotFoundFailure>());
      expect((await repository.delete(404).run()).getLeft().toNullable(), isA<EntryNotFoundFailure>());
      expect(changes, isEmpty);
    });

    test('delete then restore brings back the same entry', () async {
      final Entry saved = _right(await repository.add(_draft()).run());
      expect(_right(await repository.delete(saved.id).run()), saved);
      expect(_right(await repository.entriesBetween(_today, _today).run()), isEmpty);
      expect(_right(await repository.restore(saved).run()), saved);
    });

    test('restoring an id that exists again is a DatabaseFailure', () async {
      final Entry saved = _right(await repository.add(_draft()).run());
      expect((await repository.restore(saved).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('a database error becomes DatabaseFailure', () async {
      await database.close();
      expect((await repository.add(_draft()).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('an unreadable stored row becomes InvalidDataFailure', () async {
      await database.db.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: 100,
        TransactionColumns.currency: 'XYZ',
        TransactionColumns.kind: EntryKindValues.spent,
        TransactionColumns.categoryId: 1,
        TransactionColumns.date: '2026-10-26',
        TransactionColumns.createdAt: '2026-10-26T00:00:00',
      });
      expect((await repository.entriesBetween(_today, _today).run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });
  });

  group('LedgerRepositoryImpl keeps when an entry was first saved', () {
    late FakeClock clock;
    late LedgerRepositoryImpl timed;

    setUp(() {
      clock = FakeClock(DateTime(2026, 10, 26, 10, 30));
      timed = LedgerRepositoryImpl(entries: SqfliteEntriesLocalDataSource(database), clock: clock);
      addTearDown(timed.dispose);
    });

    Future<String> storedCreatedAt(int id) async => (await database.db.query(
          Tables.transactions,
          columns: <String>[TransactionColumns.createdAt],
          where: '${TransactionColumns.id} = ?',
          whereArgs: <Object?>[id],
        ))
            .single[TransactionColumns.createdAt]! as String;

    test('editing an entry keeps its original created time', () async {
      final Entry saved = _right(await timed.add(_draft()).run());
      clock.advance(const Duration(hours: 5));
      _right(await timed.replace(saved.id, _draft(rupees: 80)).run());
      expect(await storedCreatedAt(saved.id), DateTime(2026, 10, 26, 10, 30).toIso8601String());
    });

    test('Undo after delete restores the original created time', () async {
      final Entry saved = _right(await timed.add(_draft()).run());
      _right(await timed.delete(saved.id).run());
      clock.advance(const Duration(seconds: 4));
      _right(await timed.restore(saved).run());
      expect(await storedCreatedAt(saved.id), DateTime(2026, 10, 26, 10, 30).toIso8601String());
    });

    test('a new entry is stamped with the clock\'s now', () async {
      final Entry saved = _right(await timed.add(_draft()).run());
      expect(await storedCreatedAt(saved.id), DateTime(2026, 10, 26, 10, 30).toIso8601String());
    });
  });

  group('LedgerRepositoryImpl.firstLoggedOn (BR-12)', () {
    late FakeClock clock;
    late LedgerRepositoryImpl timed;

    setUp(() {
      clock = FakeClock(DateTime(2026, 10, 26, 23, 59));
      timed = LedgerRepositoryImpl(entries: SqfliteEntriesLocalDataSource(database), clock: clock);
      addTearDown(timed.dispose);
    });

    test('an empty ledger was never logged in', () async {
      expect(_right(await timed.firstLoggedOn().run()), const Option<CalendarDate>.none());
    });

    test('is the day the earliest entry was saved, not the date it was given', () async {
      _right(await timed.add(_draft(date: const CalendarDate(2026, 10, 4))).run());
      clock.advance(const Duration(days: 3));
      _right(await timed.add(_draft()).run());
      expect(_right(await timed.firstLoggedOn().run()), const Option<CalendarDate>.of(CalendarDate(2026, 10, 26)));
    });

    test('a database error becomes DatabaseFailure', () async {
      await database.close();
      expect((await timed.firstLoggedOn().run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('an unreadable created time becomes InvalidDataFailure', () async {
      await database.db.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: 100,
        TransactionColumns.currency: 'INR',
        TransactionColumns.kind: EntryKindValues.spent,
        TransactionColumns.categoryId: 1,
        TransactionColumns.date: '2026-10-26',
        TransactionColumns.createdAt: 'yesterday',
      });
      expect((await timed.firstLoggedOn().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });
  });
  group('LedgerRepositoryImpl used entries (BR-19, D175)', () {
    Future<int> saving({String label = 'Insurance'}) => database.db.insert(Tables.recurring, <String, Object?>{
          RecurringColumns.label: label,
          RecurringColumns.amountMinor: 100000,
          RecurringColumns.kind: 'save',
          RecurringColumns.categoryId: 11,
          RecurringColumns.frequency: 'monthly',
          RecurringColumns.anchorDate: '2026-10-05',
          RecurringColumns.nextDue: '2026-11-05',
        });

    EntryDraft used(int rupees) =>
        EntryDraft(amount: Money.fromMajor(rupees), kind: EntryKind.used, categoryId: 11, date: _today, note: 'Insurance');

    Future<Entry> putIn(int ruleId, int rupees, CalendarDate date) async => _right(
          await repository
              .addForRule(
                EntryDraft(amount: Money.fromMajor(rupees), kind: EntryKind.saved, categoryId: 11, date: date),
                recurringId: ruleId,
              )
              .run(),
        );

    test('addForSaving saves a used entry with its saving_id and notifies', () async {
      final int id = await saving();

      final Entry entry = _right(await repository.addForSaving(used(4000), savingId: id).run());
      await Future<void>.delayed(Duration.zero);

      expect(entry.kind, EntryKind.used);
      expect(entry.savingId, id);
      expect(entry.recurringId, isNull);
      expect(changes, hasLength(1));
    });

    test('addForSaving for a rule that does not exist is DatabaseFailure', () async {
      expect((await repository.addForSaving(used(4000), savingId: 999).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('restore puts a used entry back with its saving_id (Undo, E96)', () async {
      final int id = await saving();
      final Entry entry = _right(await repository.addForSaving(used(4000), savingId: id).run());
      _right(await repository.delete(entry.id).run());

      final Entry restored = _right(await repository.restore(entry).run());

      expect(restored, entry);
      expect(restored.savingId, id);
    });

    test('replace keeps a used entry saving_id', () async {
      final int id = await saving();
      final Entry entry = _right(await repository.addForSaving(used(4000), savingId: id).run());

      final Entry replaced = _right(await repository.replace(entry.id, used(3000)).run());

      expect(replaced.savingId, id);
      expect(replaced.amount, Money.fromMajor(3000));
    });

    test('savingTotals sums saved rows by rule and used rows by saving', () async {
      final int id = await saving();
      await putIn(id, 6000, const CalendarDate(2026, 9, 5));
      await putIn(id, 6000, const CalendarDate(2026, 10, 5));
      _right(await repository.addForSaving(used(4000), savingId: id).run());

      final SavingTotals totals = _right(await repository.savingTotals().run());

      expect(totals.bySaving[id], (putIn: Money.fromMajor(12000), used: Money.fromMajor(4000)));
      expect(totals.anyUse, isTrue);
    });

    test('a saving with a put-in and no use has a zero used total and anyUse is false', () async {
      final int id = await saving();
      await putIn(id, 1000, const CalendarDate(2026, 10, 5));

      final SavingTotals totals = _right(await repository.savingTotals().run());

      expect(totals.bySaving[id], (putIn: Money.fromMajor(1000), used: Money.zero));
      expect(totals.anyUse, isFalse);
    });

    test('a saved entry with no rule (Put in extra) is in no saving (E100)', () async {
      _right(
        await repository
            .add(EntryDraft(amount: Money.fromMajor(2000), kind: EntryKind.saved, categoryId: 11, date: _today))
            .run(),
      );

      final SavingTotals totals = _right(await repository.savingTotals().run());

      expect(totals.bySaving, isEmpty);
    });

    test('an empty ledger has no totals and no use', () async {
      expect(_right(await repository.savingTotals().run()), const SavingTotals());
    });

    test('anyUse is true for a used entry whose saving is gone (E98)', () async {
      final int id = await saving();
      _right(await repository.addForSaving(used(4000), savingId: id).run());
      await database.db.delete(Tables.recurring, where: '${RecurringColumns.id} = ?', whereArgs: <Object?>[id]);

      final SavingTotals totals = _right(await repository.savingTotals().run());

      expect(totals.anyUse, isTrue);
      expect(totals.bySaving, isEmpty);
    });

    test('a used entry on a put-in date is accepted', () async {
      final int id = await saving();
      await putIn(id, 1000, _today);

      expect(_right(await repository.addForSaving(used(500), savingId: id).run()).date, _today);
    });

    test('savingTotals reports a closed database as DatabaseFailure', () async {
      await database.close();

      expect((await repository.savingTotals().run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });


  group('LedgerRepositoryImpl shares (BR-25, D227)', () {
    Future<List<Map<String, Object?>>> shareRows() => database.db.query(Tables.entryShares, orderBy: EntryShareColumns.personId);

    Future<Entry> splitEntry() async {
      final Entry entry = _right(await repository.add(_draft(rupees: 2400, note: 'Dinner')).run());
      for (final int person in <int>[1, 2, 3]) {
        await database.db.insert(Tables.entryShares, <String, Object?>{
          EntryShareColumns.entryId: entry.id,
          EntryShareColumns.personId: person,
          EntryShareColumns.amountMinor: Money.fromMajor(600).amountMinor,
        });
      }
      return _right(await repository.entriesBetween(_today, _today).run()).single;
    }

    test('entriesBetween returns the entry with its shares and your part', () async {
      final Entry split = await splitEntry();
      _right(await repository.add(_draft(rupees: 50, note: null)).run());
      final List<Entry> read = _right(await repository.entriesBetween(_today, _today).run());
      final Entry back = read.singleWhere((Entry e) => e.id == split.id);
      expect(back.shares, <EntryShare>[for (final int p in <int>[1, 2, 3]) EntryShare(personId: p, amount: Money.fromMajor(600))]);
      expect(back.amount, Money.fromMajor(600));
      expect(back.paid, Money.fromMajor(2400));
      expect(read.singleWhere((Entry e) => e.id != split.id).shares, isEmpty);
    });

    test('an empty range reads as no entries', () async {
      expect(_right(await repository.entriesBetween(_today, _today).run()), isEmpty);
    });

    test('delete removes the shares and restore brings entry and shares back exactly', () async {
      final Entry split = await splitEntry();
      final Entry removed = _right(await repository.delete(split.id).run());
      expect(await shareRows(), isEmpty);
      expect(removed.shares, split.shares);
      final Entry restored = _right(await repository.restore(removed).run());
      expect(restored, split);
      expect((await shareRows()).map((Map<String, Object?> r) => r[EntryShareColumns.amountMinor]), <Object?>[60000, 60000, 60000]);
    });

    test('byId reads the stored entry with its shares, as it is now', () async {
      final Entry split = await splitEntry();
      expect(_right(await repository.byId(split.id).run()), split);
    });

    test('byId of a deleted entry is EntryNotFoundFailure', () async {
      final Entry split = await splitEntry();
      _right(await repository.delete(split.id).run());
      expect((await repository.byId(split.id).run()).getLeft().toNullable(), isA<EntryNotFoundFailure>());
    });

    test('byId returns DatabaseFailure when the database is closed', () async {
      await database.close();
      expect((await repository.byId(1).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('replace leaves the shares untouched', () async {
      final Entry split = await splitEntry();
      final Entry edited = _right(await repository.replace(split.id, split.draft).run());
      expect(edited.shares, split.shares);
      expect(await shareRows(), hasLength(3));
    });
  });

  group('LedgerRepositoryImpl.paidBackBetween (BR-25)', () {
    Future<void> payback(String date, int rupees) =>
        database.db.insert(Tables.paybacks, <String, Object?>{
          PaybackColumns.personId: 1,
          PaybackColumns.amountMinor: Money.fromMajor(rupees).amountMinor,
          PaybackColumns.date: date,
          PaybackColumns.createdAt: '2026-10-26T10:00:00.000',
        });

    test('returns only the paybacks inside the range, oldest first', () async {
      await payback('2026-11-04', 50);
      await payback('2026-10-10', 200);
      await payback('2026-10-03', 100);
      await payback('2026-10-04', 300);
      final List<PaidBack> read = _right(
        await repository
            .paidBackBetween(
              const CalendarDate(2026, 10, 4),
              const CalendarDate(2026, 11, 3),
            )
            .run(),
      );
      expect(read, <PaidBack>[
        PaidBack(
          date: const CalendarDate(2026, 10, 4),
          amount: Money.fromMajor(300),
        ),
        PaidBack(
          date: const CalendarDate(2026, 10, 10),
          amount: Money.fromMajor(200),
        ),
      ]);
    });

    test('an empty table reads as no paybacks', () async {
      expect(
        _right(await repository.paidBackBetween(_today, _today).run()),
        isEmpty,
      );
    });

    test('an unreadable date becomes InvalidDataFailure', () async {
      await payback('2026-10-1x', 10);
      final Either<Failure, List<PaidBack>> read = await repository
          .paidBackBetween(
            const CalendarDate(2026, 10, 1),
            const CalendarDate(2026, 10, 31),
          )
          .run();
      expect(read.getLeft().toNullable(), isA<InvalidDataFailure>());
    });

    test('a database error becomes DatabaseFailure', () async {
      await database.close();
      expect(
        (await repository.paidBackBetween(_today, _today).run())
            .getLeft()
            .toNullable(),
        isA<DatabaseFailure>(),
      );
    });
  });
}
