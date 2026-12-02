import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/db/migrations/migrations.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/datasource/entries_local_data_source.dart';
import 'package:hisaab/ledger/data/datasource/recurring_local_data_source.dart';
import 'package:hisaab/ledger/data/repository/ledger_repository_impl.dart';
import 'package:hisaab/ledger/data/repository/recurring_repository_impl.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/test_database.dart';

T _right<T>(Either<Failure, T> result) => result.getOrElse((Failure f) => fail(f.message));

const CalendarDate _due = CalendarDate(2026, 10, 26);

void main() {
  sqfliteFfiInit();

  final RecurringDraft cardDraft = RecurringDraft(
    label: 'Credit card',
    amount: Money.fromMajor(8000),
    kind: EntryKind.spent,
    categoryId: SeedCategoryIds.cardPaid,
    schedule: const Schedule(frequency: Frequency.monthly, anchor: _due),
    nextDue: _due,
    amountMode: AmountMode.card,
  );

  group('migration 010 (BR-27)', () {
    test('the schema is at version 10', () {
      expect(migrations, hasLength(10));
      expect(AppDatabase.schemaVersion, 10);
    });

    test('upgrading a v9 database keeps a card row and payment with every new column null (E210)', () async {
      final Directory dir = await Directory.systemTemp.createTemp('hisaab_db_v9');
      addTearDown(() => dir.delete(recursive: true));
      final String path = p.join(dir.path, AppDatabase.fileName);
      final Database old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 9,
          onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (Database db, int _) => runMigrations(db, from: 0, to: 9),
        ),
      );
      await old.insert(Tables.recurring, <String, Object?>{
        RecurringColumns.id: 9,
        RecurringColumns.label: 'Credit card',
        RecurringColumns.amountMinor: 800000,
        RecurringColumns.kind: EntryKindValues.spent,
        RecurringColumns.categoryId: SeedCategoryIds.cardPaid,
        RecurringColumns.frequency: FrequencyValues.monthly,
        RecurringColumns.anchorDate: '2026-10-26',
        RecurringColumns.nextDue: '2026-10-26',
        RecurringColumns.amountMode: AmountModeValues.card,
      });
      await old.insert(Tables.transactions, <String, Object?>{
        TransactionColumns.amountMinor: 800000,
        TransactionColumns.kind: EntryKindValues.cardPaid,
        TransactionColumns.categoryId: SeedCategoryIds.cardPaid,
        TransactionColumns.date: '2026-10-26',
        TransactionColumns.recurringId: 9,
        TransactionColumns.createdAt: '2026-10-26T09:00:00.000',
      });
      await old.close();

      final AppDatabase upgraded = _right(await AppDatabase.open(factory: databaseFactoryFfi, path: path, singleInstance: false).run());
      addTearDown(upgraded.close);
      final Map<String, Object?> rule = (await upgraded.db.query(Tables.recurring)).single;
      final Map<String, Object?> entry = (await upgraded.db.query(Tables.transactions)).single;
      expect(rule[RecurringColumns.cardLimitMinor], isNull);
      expect(rule[RecurringColumns.cardInterestBp], isNull);
      expect(entry[TransactionColumns.cardPaidFull], isNull);
      expect(entry[TransactionColumns.cardOnTime], isNull);
    });

    test('the columns refuse values outside their range', () async {
      final Database db = (await openTestDatabase()).db;
      final int id = await db.insert(Tables.recurring, RecurringMapperRow.of(cardDraft));
      Future<void> setRule(String column, int value) => db.update(Tables.recurring, <String, Object?>{column: value}, where: 'id = ?', whereArgs: <Object?>[id]);
      await expectLater(setRule(RecurringColumns.cardLimitMinor, 0), throwsA(isA<DatabaseException>()));
      await expectLater(setRule(RecurringColumns.cardInterestBp, 1000), throwsA(isA<DatabaseException>()));
      await expectLater(setRule(RecurringColumns.cardInterestBp, 0), throwsA(isA<DatabaseException>()));
      await expectLater(
        db.insert(Tables.transactions, <String, Object?>{
          TransactionColumns.amountMinor: 100,
          TransactionColumns.kind: EntryKindValues.cardPaid,
          TransactionColumns.categoryId: SeedCategoryIds.cardPaid,
          TransactionColumns.date: '2026-10-26',
          TransactionColumns.createdAt: '2026-10-26T09:00:00.000',
          TransactionColumns.cardPaidFull: 2,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('card check round trip (BR-27)', () {
    late AppDatabase database;

    setUp(() async {
      database = await openTestDatabase();
    });

    test('a card bill keeps its limit and interest, and clearing them writes null', () async {
      final RecurringRepositoryImpl rules =
          RecurringRepositoryImpl(recurring: SqfliteRecurringLocalDataSource(database), clock: FakeClock(DateTime(2026, 10, 26, 9)));
      final RecurringRule added = _right(await rules
          .add(RecurringDraft(
            label: cardDraft.label,
            amount: cardDraft.amount,
            kind: cardDraft.kind,
            categoryId: cardDraft.categoryId,
            schedule: cardDraft.schedule,
            nextDue: cardDraft.nextDue,
            amountMode: AmountMode.card,
            cardLimit: Option<Money>.of(Money.fromMajor(100000)),
            cardInterest: CardInterest.of(375),
          ))
          .run());
      expect(added.cardLimit, Option<Money>.of(Money.fromMajor(100000)));
      final RecurringRule read = _right(await rules.activeRules().run()).single;
      expect(read.cardLimit, Option<Money>.of(Money.fromMajor(100000)));
      expect(read.cardInterest, CardInterest.of(375));

      await rules.update(read.copyWith(cardLimit: const Option<Money>.none(), cardInterest: const Option<CardInterest>.none())).run();
      final RecurringRule cleared = _right(await rules.activeRules().run()).single;
      expect(cleared.cardLimit, const Option<Money>.none());
      expect(cleared.cardInterest, const Option<CardInterest>.none());
    });

    test('a card payment keeps its answers, and an edit without answers keeps them too', () async {
      final LedgerRepositoryImpl ledger =
          LedgerRepositoryImpl(entries: SqfliteEntriesLocalDataSource(database), clock: FakeClock(DateTime(2026, 10, 28, 9)));
      addTearDown(ledger.dispose);
      const CardAnswers answers = CardAnswers(paidInFull: false, onTime: false);
      final EntryDraft paid = EntryDraft(
        amount: Money.fromMajor(3000),
        kind: EntryKind.cardPaid,
        categoryId: SeedCategoryIds.cardPaid,
        date: _due,
        note: 'Credit card',
        card: const Option<CardAnswers>.of(answers),
      );
      final Entry saved = _right(await ledger.add(paid).run());
      expect(saved.card, const Option<CardAnswers>.of(answers));

      final Entry edited = _right(await ledger
          .replace(saved.id, EntryDraft(amount: Money.fromMajor(3500), kind: EntryKind.cardPaid, categoryId: SeedCategoryIds.cardPaid, date: _due))
          .run());
      expect(edited.amount, Money.fromMajor(3500));
      expect(edited.card, const Option<CardAnswers>.of(answers));
    });
  });
}

/// The row a rule draft is stored as, for writing straight to the table.
abstract final class RecurringMapperRow {
  static Map<String, Object?> of(RecurringDraft draft) => <String, Object?>{
        RecurringColumns.label: draft.label,
        RecurringColumns.amountMinor: draft.amount.amountMinor,
        RecurringColumns.kind: EntryKindValues.spent,
        RecurringColumns.categoryId: draft.categoryId,
        RecurringColumns.frequency: FrequencyValues.monthly,
        RecurringColumns.anchorDate: draft.schedule.anchor.toIso(),
        RecurringColumns.nextDue: draft.nextDue.toIso(),
        RecurringColumns.amountMode: AmountModeValues.card,
      };
}
