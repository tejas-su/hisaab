import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fakes/fake_shares_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

Entry _entry({int rupees = 2400, EntryKind kind = EntryKind.spent, int? recurringId, bool isNotLogged = false}) => Entry(
  id: 7,
  amount: Money.fromMajor(rupees),
  kind: kind,
  categoryId: 1,
  date: WorkedExample.today,
  createdAt: WorkedExample.now,
  recurringId: recurringId,
  isNotLogged: isNotLogged,
);

List<EntryShare> _each(int people, Money amount) =>
    List<EntryShare>.generate(people, (int i) => EntryShare(personId: i + 1, amount: amount));

void main() {
  late FakeSharesRepository shares;
  late SplitEntry splitEntry;

  setUp(() {
    shares = FakeSharesRepository();
    splitEntry = SplitEntry(shares: shares);
  });

  Future<Either<Failure, Unit>> split(Entry entry, List<EntryShare> list) =>
      splitEntry(SplitEntryParams(entry: entry, shares: list)).run();

  group('SplitEntry', () {
    test('stores the shares of a typed Spent entry (₹2,400 with 3 people at ₹600)', () async {
      final List<EntryShare> list = _each(3, Money.fromMajor(600));
      expect(await split(_entry(), list), Either<Failure, Unit>.right(unit));
      expect(shares.setSharesCalls.single.$1, 7);
      expect(shares.setSharesCalls.single.$2, list);
    });

    test('accepts shares adding up to the whole paid amount (your part ₹0)', () async {
      expect(await split(_entry(rupees: 1000), _each(2, Money.fromMajor(500))), Either<Failure, Unit>.right(unit));
    });

    test('accepts 9 people at ₹1 each', () async {
      expect(await split(_entry(rupees: 10), _each(9, Money.fromMajor(1))), Either<Failure, Unit>.right(unit));
    });

    test('an empty list clears the split', () async {
      expect(await split(_entry(), const <EntryShare>[]), Either<Failure, Unit>.right(unit));
      expect(shares.setSharesCalls.single.$2, isEmpty);
    });

    test('checks the sum against what was paid, not the your part of an entry already split', () async {
      final Entry split600 = _entry(rupees: 1200).withShares(_each(2, Money.fromMajor(600)));
      expect(await split(split600, _each(3, Money.fromMajor(400))), Either<Failure, Unit>.right(unit));
    });

    final Map<String, Entry> notSplittable = <String, Entry>{
      'Got': _entry(kind: EntryKind.got),
      'Saved': _entry(kind: EntryKind.saved),
      'Used': _entry(kind: EntryKind.used),
      'posted by a bill': _entry(recurringId: 2),
      'Not logged': _entry(isNotLogged: true),
    };
    for (final MapEntry<String, Entry>(key: String name, value: Entry entry) in notSplittable.entries) {
      test('refuses a $name entry with NotSplittableFailure and writes nothing', () async {
        final Either<Failure, Unit> result = await split(entry, _each(1, Money.fromMajor(100)));
        expect(result.getLeft().toNullable(), isA<NotSplittableFailure>());
        expect(shares.setSharesCalls, isEmpty);
      });
    }

    final Map<String, (Entry, List<EntryShare>)> invalid = <String, (Entry, List<EntryShare>)>{
      '10 people': (_entry(), _each(10, Money.fromMajor(1))),
      'a share of ₹0': (_entry(), _each(1, Money.zero)),
      'a share of 99 paise': (_entry(), _each(1, const Money(99))),
      'shares ₹1 above what was paid': (_entry(rupees: 1000), _each(2, Money.fromMajor(500)) + _each(1, Money.fromMajor(1))),
    };
    for (final MapEntry<String, (Entry, List<EntryShare>)>(key: String name, value: (Entry, List<EntryShare>) input)
        in invalid.entries) {
      test('refuses $name with InvalidSplitFailure and writes nothing', () async {
        final Either<Failure, Unit> result = await split(input.$1, input.$2);
        expect(result.getLeft().toNullable(), isA<InvalidSplitFailure>());
        expect(shares.setSharesCalls, isEmpty);
      });
    }

    test('passes a database failure through', () async {
      shares.failure = DatabaseFailure('disk');
      final Either<Failure, Unit> result = await split(_entry(), _each(1, Money.fromMajor(100)));
      expect(result.getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('params compare by value', () {
      expect(
        SplitEntryParams(entry: _entry(), shares: _each(1, Money.fromMajor(1))),
        SplitEntryParams(entry: _entry(), shares: _each(1, Money.fromMajor(1))),
      );
    });
  });
}
