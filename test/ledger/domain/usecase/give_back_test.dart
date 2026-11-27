import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/ledger/split_dinner.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  late SplitDinner story;
  late GiveBack giveBack;
  late PersonBalance rahul;

  setUp(() async {
    story = SplitDinner();
    giveBack = GiveBack(shares: story.shares, clock: story.clock);
    final List<int> ids = await story.split();
    rahul = (await story.balances()).firstWhere((PersonBalance b) => b.person.id == ids[0]);
  });

  tearDown(() => story.dispose());

  Future<Either<Failure, Payback>> give(int rupees) =>
      giveBack(GiveBackParams(balance: rahul, amount: Money.fromMajor(rupees))).run();

  group('GiveBack', () {
    test('records Rahul\'s ₹600, dated today', () async {
      final Payback payback = (await give(600)).getOrElse((Failure f) => fail(f.message));
      expect((payback.personId, payback.amount, payback.date), (rahul.person.id, Money.fromMajor(600), WorkedExample.today));
      expect(story.shares.paybackRows, <Payback>[payback]);
    });

    test('takes ₹1, the least', () async {
      expect((await give(1)).map((Payback p) => p.amount), Either<Failure, Money>.right(Money.fromMajor(1)));
    });

    test('spec §4.2: ₹600 back today raises the hero from ₹630 to ₹696', () async {
      expect((await story.summary()).safeToday, Money.fromMajor(630));
      await give(600);
      expect((await story.summary()).safeToday, Money.fromMajor(696));
    });

    final Map<String, Money> refused = <String, Money>{
      'E175: ₹1 more than owed': Money.fromMajor(601),
      '₹0': Money.zero,
      '99 paise': const Money(99),
      'a negative amount': Money.fromMajor(-5),
    };
    for (final MapEntry<String, Money>(key: String name, value: Money amount) in refused.entries) {
      test('refuses $name with InvalidAmountFailure and writes nothing', () async {
        final Either<Failure, Payback> result = await giveBack(GiveBackParams(balance: rahul, amount: amount)).run();
        expect(result.getLeft().toNullable(), isA<InvalidAmountFailure>());
        expect(story.shares.paybackRows, isEmpty);
      });
    }

    test('passes a database failure through', () async {
      story.shares.failure = DatabaseFailure('disk');
      expect((await give(600)).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('params compare by value', () {
      expect(
        GiveBackParams(balance: rahul, amount: Money.fromMajor(5)),
        GiveBackParams(balance: rahul, amount: Money.fromMajor(5)),
      );
    });
  });
}
