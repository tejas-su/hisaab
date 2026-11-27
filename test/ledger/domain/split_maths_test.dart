import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';

Money rs(int r) => Money.fromMajor(r);

EntryShare share(int id, int r) => EntryShare(personId: id, amount: rs(r));

void main() {
  group('even', () {
    test('2,400 with three people is 600 each', () {
      expect(SplitMaths.even(rs(2400), <int>[1, 2, 3]), <EntryShare>[share(1, 600), share(2, 600), share(3, 600)]);
    });
    test('E168: 1,000 with two floors to 333 each, leaving you 334', () {
      final List<EntryShare> shares = SplitMaths.even(rs(1000), <int>[1, 2]);
      expect(shares, <EntryShare>[share(1, 333), share(2, 333)]);
      expect(rs(1000) - shares.fold(Money.zero, (Money s, EntryShare e) => s + e.amount), rs(334));
    });
    test('floors a paise amount to whole rupees', () {
      expect(SplitMaths.even(const Money(100050), <int>[1]), <EntryShare>[share(1, 500)]);
    });
    test('zero paid, no people, or shares under a rupee give nothing', () {
      expect(SplitMaths.even(Money.zero, <int>[1, 2]), isEmpty);
      expect(SplitMaths.even(rs(2400), <int>[]), isEmpty);
      expect(SplitMaths.even(rs(1), <int>[1, 2]), isEmpty);
    });
  });

  group('withShare', () {
    final List<EntryShare> base = SplitMaths.even(rs(2400), <int>[1, 2, 3]);
    test('sets one share and leaves the others', () {
      final List<EntryShare> out = SplitMaths.withShare(rs(2400), base, 1, rs(300)).getOrElse(() => <EntryShare>[]);
      expect(out, <EntryShare>[share(1, 300), share(2, 600), share(3, 600)]);
    });
    test('E170: a share that puts your part below zero is None', () {
      expect(SplitMaths.withShare(rs(2400), base, 1, rs(601)).isNone(), isFalse);
      expect(SplitMaths.withShare(rs(2400), base, 1, rs(1201)).isNone(), isTrue);
      expect(SplitMaths.withShare(rs(2400), base, 1, rs(2401)).isNone(), isTrue);
    });
    test('leaving your part at exactly zero is allowed', () {
      expect(SplitMaths.withShare(rs(2400), base, 1, rs(1200)).isSome(), isTrue);
    });
  });

  group('canAdd', () {
    test('E169: paid 5 takes you plus three people, not four', () {
      expect(SplitMaths.canAdd(rs(5), 3), isTrue);
      expect(SplitMaths.canAdd(rs(5), 4), isFalse);
    });
    test('agrees with even: every person canAdd allows still gets at least a rupee', () {
      final List<int> ids = <int>[];
      while (SplitMaths.canAdd(rs(5), ids.length)) {
        ids.add(ids.length + 1);
      }
      final List<EntryShare> shares = SplitMaths.even(rs(5), ids);
      expect(ids, hasLength(4));
      expect(shares, isNotEmpty);
      expect(shares.every((EntryShare e) => e.amount.amountMinor >= Money.fromMajor(1).amountMinor), isTrue);
    });
    test('never more than nine', () {
      expect(SplitMaths.canAdd(rs(100000), 8), isTrue);
      expect(SplitMaths.canAdd(rs(100000), 9), isFalse);
      expect(SplitMaths.maxPeople, 9);
    });
  });
}
