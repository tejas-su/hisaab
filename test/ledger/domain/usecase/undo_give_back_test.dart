import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/ledger/split_dinner.dart';

void main() {
  late SplitDinner story;
  late UndoGiveBack undoGiveBack;
  late Payback payback;

  setUp(() async {
    story = SplitDinner();
    undoGiveBack = UndoGiveBack(shares: story.shares);
    final List<int> ids = await story.split();
    final PersonBalance rahul = (await story.balances()).firstWhere((PersonBalance b) => b.person.id == ids[0]);
    payback = (await GiveBack(shares: story.shares, clock: story.clock)(
      GiveBackParams(balance: rahul, amount: Money.fromMajor(600)),
    ).run())
        .getOrElse((Failure f) => fail(f.message));
  });

  tearDown(() => story.dispose());

  group('UndoGiveBack', () {
    test('deletes the payback', () async {
      expect(await undoGiveBack(payback).run(), Either<Failure, Unit>.right(unit));
      expect(story.shares.deletedPaybacks, <int>[payback.id]);
      expect(story.shares.paybackRows, isEmpty);
    });

    test('E179: Got it back then Undo gives exactly the summary and balances from before', () async {
      await undoGiveBack(payback).run();
      final CycleSummary before = await story.summary();
      final List<PersonBalance> balancesBefore = await story.balances();
      final PersonBalance rahul = balancesBefore.firstWhere((PersonBalance b) => b.person.id == payback.personId);
      final Payback again = (await GiveBack(shares: story.shares, clock: story.clock)(
        GiveBackParams(balance: rahul, amount: Money.fromMajor(600)),
      ).run())
          .getOrElse((Failure f) => fail(f.message));
      expect((await story.summary()).safeToday > before.safeToday, isTrue);
      await undoGiveBack(again).run();
      expect(await story.summary(), before);
      expect(await story.balances(), balancesBefore);
    });

    test('passes a database failure through', () async {
      story.shares.failure = DatabaseFailure('disk');
      expect((await undoGiveBack(payback).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
