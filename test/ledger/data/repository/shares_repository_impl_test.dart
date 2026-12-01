import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/datasource/entries_local_data_source.dart';
import 'package:hisaab/ledger/data/datasource/shares_local_data_source.dart';
import 'package:hisaab/ledger/data/repository/ledger_repository_impl.dart';
import 'package:hisaab/ledger/data/repository/shares_repository_impl.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/paid_back.dart';
import 'package:hisaab/ledger/domain/entities/payback.dart';
import 'package:hisaab/ledger/domain/entities/person.dart';
import 'package:hisaab/ledger/domain/entities/share_record.dart';
import 'package:hisaab/ledger/domain/failures/ledger_failures.dart';

import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/test_database.dart';

T _right<T>(Either<Failure, T> result) => result.getOrElse((Failure f) => fail(f.message));

void main() {
  late AppDatabase database;
  late FakeClock clock;
  late int changes;
  late SharesRepositoryImpl repository;

  SharesRepositoryImpl build() => SharesRepositoryImpl(
    source: SqfliteSharesLocalDataSource(database),
    clock: clock,
    onChanged: () => changes++,
  );

  Future<int> entry({String date = '2026-10-20', int paise = 30000, String? note}) => database.db.insert(
    Tables.transactions,
    <String, Object?>{
      TransactionColumns.amountMinor: paise,
      TransactionColumns.currency: 'INR',
      TransactionColumns.kind: 'out',
      TransactionColumns.categoryId: 1,
      TransactionColumns.date: date,
      TransactionColumns.note: note,
      TransactionColumns.createdAt: '2026-10-20T10:00:00.000',
    },
  );

  Future<Person> person(String name) async => _right(await repository.personNamed(name).run());

  setUp(() async {
    database = await openTestDatabase();
    clock = FakeClock(DateTime(2026, 10, 26, 10, 30));
    changes = 0;
    repository = build();
  });

  group('personNamed', () {
    test('adds a person, trimmed, stamped now, and emits once', () async {
      final Person rahul = _right(await repository.personNamed('  Rahul ').run());
      expect(rahul.name, 'Rahul');
      expect(rahul.lastUsedAt, DateTime(2026, 10, 26, 10, 30));
      expect(changes, 1);
    });

    test('E171: finds the existing person ignoring case and stamps last_used_at', () async {
      final Person first = await person('Rahul');
      clock.advance(const Duration(days: 1));
      final Person again = await person('rahul');
      expect(again.id, first.id);
      expect(again.name, 'Rahul');
      expect(again.lastUsedAt, DateTime(2026, 10, 27, 10, 30));
      expect(_right(await repository.people().run()), hasLength(1));
    });

    test('E185: 21 characters is InvalidNameFailure and writes nothing', () async {
      final Either<Failure, Person> result = await repository.personNamed('a' * 21).run();
      expect(result.getLeft().toNullable(), isA<InvalidNameFailure>());
      expect(changes, 0);
      expect(_right(await repository.people().run()), isEmpty);
    });

    test('20 characters is fine; empty and blank are InvalidNameFailure', () async {
      expect((await repository.personNamed('a' * 20).run()).isRight(), isTrue);
      expect((await repository.personNamed('').run()).getLeft().toNullable(), isA<InvalidNameFailure>());
      expect((await repository.personNamed('   ').run()).getLeft().toNullable(), isA<InvalidNameFailure>());
    });
  });

  group('renamePerson', () {
    test('renames, trimmed, keeps the id and last use, and emits once', () async {
      final Person rahul = await person('Rahul');
      changes = 0;
      clock.advance(const Duration(days: 1));
      _right(await repository.renamePerson(rahul.id, '  Rahul S ').run());
      expect(_right(await repository.people().run()), <Person>[Person(id: rahul.id, name: 'Rahul S', lastUsedAt: rahul.lastUsedAt)]);
      expect(changes, 1);
    });

    test('changing only the case of their own name is fine', () async {
      final Person rahul = await person('rahul');
      _right(await repository.renamePerson(rahul.id, 'Rahul').run());
      expect(_right(await repository.people().run()).single.name, 'Rahul');
    });

    test('E199: another person\'s name, in any case, is PersonNameTakenFailure and writes nothing', () async {
      final Person rahul = await person('Rahul');
      await person('Priya');
      changes = 0;
      final Either<Failure, Unit> result = await repository.renamePerson(rahul.id, 'PRIYA').run();
      expect(result.getLeft().toNullable(), isA<PersonNameTakenFailure>());
      expect(_right(await repository.people().run()).map((Person p) => p.name), containsAll(<String>['Rahul', 'Priya']));
      expect(changes, 0);
    });

    test('blank and 21 characters are InvalidNameFailure; 20 is fine', () async {
      final Person rahul = await person('Rahul');
      expect((await repository.renamePerson(rahul.id, '   ').run()).getLeft().toNullable(), isA<InvalidNameFailure>());
      expect((await repository.renamePerson(rahul.id, 'A' * 21).run()).getLeft().toNullable(), isA<InvalidNameFailure>());
      _right(await repository.renamePerson(rahul.id, 'A' * 20).run());
      expect(_right(await repository.people().run()).single.name, 'A' * 20);
    });
  });

  group('people', () {
    test('is empty at first and ordered by last use, newest first', () async {
      expect(_right(await repository.people().run()), isEmpty);
      await person('Asha');
      clock.advance(const Duration(minutes: 1));
      await person('Ben');
      clock.advance(const Duration(minutes: 1));
      await person('asha');
      expect(_right(await repository.people().run()).map((Person p) => p.name), <String>['Asha', 'Ben']);
    });
  });

  group('setShares', () {
    test('replaces rather than appends, stamps people, emits once per write', () async {
      final int id = await entry();
      final Person asha = await person('Asha');
      final Person ben = await person('Ben');
      changes = 0;
      clock.advance(const Duration(days: 1));

      _right(
        await repository
            .setShares(id, <EntryShare>[
              EntryShare(personId: asha.id, amount: const Money(10000)),
              EntryShare(personId: ben.id, amount: const Money(5000)),
            ])
            .run(),
      );
      expect(changes, 1);
      _right(await repository.setShares(id, <EntryShare>[EntryShare(personId: ben.id, amount: const Money(7000))]).run());
      expect(changes, 2);

      final List<ShareRecord> records = _right(await repository.shareRecords().run());
      expect(records, hasLength(1));
      expect(records.single.personId, ben.id);
      expect(records.single.amount, const Money(7000));
      final List<Person> people = _right(await repository.people().run());
      expect(people.every((Person p) => p.lastUsedAt == DateTime(2026, 10, 27, 10, 30)), isTrue);
    });

    test('an empty list clears the split', () async {
      final int id = await entry();
      final Person asha = await person('Asha');
      _right(await repository.setShares(id, <EntryShare>[EntryShare(personId: asha.id, amount: const Money(100))]).run());
      _right(await repository.setShares(id, const <EntryShare>[]).run());
      expect(_right(await repository.shareRecords().run()), isEmpty);
    });
  });

  group('shareRecords', () {
    test('joins the entry for date, category and note', () async {
      final int id = await entry(date: '2026-10-20', note: 'Dinner');
      final Person asha = await person('Asha');
      _right(await repository.setShares(id, <EntryShare>[EntryShare(personId: asha.id, amount: const Money(12000))]).run());
      expect(_right(await repository.shareRecords().run()), <ShareRecord>[
        ShareRecord(
          entryId: id,
          personId: asha.id,
          amount: const Money(12000),
          date: const CalendarDate(2026, 10, 20),
          categoryId: 1,
          note: 'Dinner',
        ),
      ]);
    });
  });

  group('bad stored dates', () {
    test('a share whose entry date is unreadable gives InvalidDataFailure', () async {
      final int id = await entry(date: 'not-a-date');
      final Person asha = await person('Asha');
      _right(await repository.setShares(id, <EntryShare>[EntryShare(personId: asha.id, amount: const Money(100))]).run());
      expect((await repository.shareRecords().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });

    test('a payback with an unreadable date gives InvalidDataFailure', () async {
      final Person asha = await person('Asha');
      await database.db.insert(Tables.paybacks, <String, Object?>{
        PaybackColumns.personId: asha.id,
        PaybackColumns.amountMinor: 100,
        PaybackColumns.date: '2026-13-45',
        PaybackColumns.createdAt: '2026-10-26T10:30:00.000',
      });
      expect((await repository.paybacks().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });
  });

  group('paybacks', () {
    test('add returns the row, lists it, and delete removes it; each write emits once', () async {
      final Person asha = await person('Asha');
      changes = 0;
      final Payback added = _right(
        await repository.addPayback(asha.id, const Money(5000), const CalendarDate(2026, 10, 25)).run(),
      );
      expect(added.personId, asha.id);
      expect(added.amount, const Money(5000));
      expect(added.date, const CalendarDate(2026, 10, 25));
      expect(changes, 1);
      expect(_right(await repository.paybacks().run()), <Payback>[added]);

      _right(await repository.deletePayback(added.id).run());
      expect(changes, 2);
      expect(_right(await repository.paybacks().run()), isEmpty);
    });

    test('a payback written here is read by LedgerRepositoryImpl.paidBackBetween on the same database', () async {
      final Person asha = await person('Asha');
      _right(await repository.addPayback(asha.id, const Money(5000), const CalendarDate(2026, 10, 25)).run());
      final LedgerRepositoryImpl ledger = LedgerRepositoryImpl(
        entries: SqfliteEntriesLocalDataSource(database),
        clock: clock,
      );
      addTearDown(ledger.dispose);
      final List<PaidBack> paid = _right(
        await ledger.paidBackBetween(const CalendarDate(2026, 10, 1), const CalendarDate(2026, 10, 31)).run(),
      );
      expect(paid, <PaidBack>[const PaidBack(date: CalendarDate(2026, 10, 25), amount: Money(5000))]);
    });
  });

  group('setShareAmounts', () {
    test('updates amounts, deletes a row at 0, in one write that emits once', () async {
      final int id = await entry();
      final Person asha = await person('Asha');
      final Person ben = await person('Ben');
      _right(
        await repository
            .setShares(id, <EntryShare>[
              EntryShare(personId: asha.id, amount: const Money(10000)),
              EntryShare(personId: ben.id, amount: const Money(5000)),
            ])
            .run(),
      );
      changes = 0;
      _right(
        await repository
            .setShareAmounts(<({int entryId, int personId, Money amount})>[
              (entryId: id, personId: asha.id, amount: const Money(2500)),
              (entryId: id, personId: ben.id, amount: Money.zero),
            ])
            .run(),
      );
      expect(changes, 1);
      final List<ShareRecord> records = _right(await repository.shareRecords().run());
      expect(records.map((ShareRecord r) => (r.personId, r.amount)), <(int, Money)>[(asha.id, const Money(2500))]);
    });

    test('E179: an amount for a deleted share puts the row back, as Undo of Won\'t pay needs', () async {
      final int id = await entry();
      final Person asha = await person('Asha');
      _right(await repository.setShares(id, <EntryShare>[EntryShare(personId: asha.id, amount: const Money(10000))]).run());
      final List<({int entryId, int personId, Money amount})> writeOff = <({int entryId, int personId, Money amount})>[
        (entryId: id, personId: asha.id, amount: Money.zero),
      ];
      _right(await repository.setShareAmounts(writeOff).run());
      _right(
        await repository
            .setShareAmounts(<({int entryId, int personId, Money amount})>[
              (entryId: id, personId: asha.id, amount: const Money(10000)),
            ])
            .run(),
      );
      final List<ShareRecord> records = _right(await repository.shareRecords().run());
      expect(records.map((ShareRecord r) => (r.personId, r.amount)), <(int, Money)>[(asha.id, const Money(10000))]);
    });
  });

  test('a thrown DatabaseException (the amount CHECK) maps to DatabaseFailure and does not emit', () async {
    final int id = await entry();
    final Person asha = await person('Asha');
    changes = 0;
    final Either<Failure, Unit> result = await repository
        .setShares(id, <EntryShare>[EntryShare(personId: asha.id, amount: Money.zero)])
        .run();
    expect(result.getLeft().toNullable(), isA<DatabaseFailure>());
    expect(changes, 0);
  });
}
