import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/ledger/split_dinner.dart';

void main() {
  late SplitDinner story;
  late UndoWriteOff undoWriteOff;
  late int rahulId;

  setUp(() async {
    story = SplitDinner();
    undoWriteOff = UndoWriteOff(ledger: story.ledger, shares: story.shares);
    rahulId = (await story.split())[0];
  });

  tearDown(() => story.dispose());

  Future<WriteOffOutcome> writeOffRahul() async {
    final PersonBalance rahul = (await story.balances()).firstWhere((PersonBalance b) => b.person.id == rahulId);
    return (await WriteOff(shares: story.shares)(rahul).run()).getOrElse((Failure f) => fail(f.message));
  }

  group('UndoWriteOff', () {
    test('puts the old share amounts back', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      expect(await undoWriteOff(outcome).run(), Either<Failure, Unit>.right(unit));
      expect(story.shares.setShareAmountsCalls.last, outcome.previous);
    });

    test('E179: Won\'t pay then Undo gives exactly the summary, dinner and balances from before', () async {
      final CycleSummary before = await story.summary();
      final List<PersonBalance> balancesBefore = await story.balances();
      Entry dinner() => story.ledger.entries.firstWhere((Entry e) => e.id == SplitDinner.dinner.id);
      final Entry dinnerBefore = dinner();
      final WriteOffOutcome outcome = await writeOffRahul();
      expect(await story.summary(), isNot(before));
      await undoWriteOff(outcome).run();
      expect(await story.summary(), before);
      expect(await story.balances(), balancesBefore);
      expect(dinner().amount, dinnerBefore.amount);
      expect(dinner().shares, unorderedEquals(dinnerBefore.shares));
    });

    Entry dinner() => story.ledger.entries.firstWhere((Entry e) => e.id == SplitDinner.dinner.id);

    Future<void> editDinnerTo(int rupees) async {
      final Entry now = dinner();
      final EntryDraft draft = EntryDraft(amount: Money.fromMajor(rupees), kind: now.kind, categoryId: now.categoryId, date: now.date);
      (await story.ledger.replace(now.id, draft).run()).getOrElse((Failure f) => fail(f.message));
    }

    test('skips an entry deleted in the Undo window: nothing is written and it stays deleted', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      (await story.ledger.delete(SplitDinner.dinner.id).run()).getOrElse((Failure f) => fail(f.message));
      final int writes = story.shares.setShareAmountsCalls.length;
      expect(await undoWriteOff(outcome).run(), Either<Failure, Unit>.right(unit));
      expect(story.shares.setShareAmountsCalls, hasLength(writes));
      expect(story.ledger.entries.where((Entry e) => e.id == SplitDinner.dinner.id), isEmpty);
    });

    test('keeps an entry edited down so the old shares no longer fit (₹2,400 → ₹1,500): your part never goes below ₹0', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      await editDinnerTo(1500);
      final int writes = story.shares.setShareAmountsCalls.length;
      expect(await undoWriteOff(outcome).run(), Either<Failure, Unit>.right(unit));
      expect(story.shares.setShareAmountsCalls, hasLength(writes));
      expect(dinner().amount, Money.fromMajor(300));
      expect(dinner().shares.map((EntryShare s) => s.personId), isNot(contains(rahulId)));
    });

    test('restores an entry edited down whose old shares still fit exactly (₹2,400 → ₹1,800, your part ₹0)', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      await editDinnerTo(1800);
      expect(await undoWriteOff(outcome).run(), Either<Failure, Unit>.right(unit));
      expect(story.shares.setShareAmountsCalls.last, outcome.previous);
      expect(dinner().amount, Money.zero);
    });

    test('passes a failed read of the entry through and writes nothing', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      final int writes = story.shares.setShareAmountsCalls.length;
      story.ledger.failure = DatabaseFailure('disk');
      expect((await undoWriteOff(outcome).run()).getLeft().toNullable(), isA<DatabaseFailure>());
      expect(story.shares.setShareAmountsCalls, hasLength(writes));
    });

    test('passes a database failure through', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      story.shares.failure = DatabaseFailure('disk');
      expect((await undoWriteOff(outcome).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });

    test('outcomes compare by value', () async {
      final WriteOffOutcome outcome = await writeOffRahul();
      expect(WriteOffOutcome(person: outcome.person, amount: outcome.amount, previous: outcome.previous), outcome);
      expect(outcome.previous.single.amount, Money.fromMajor(600));
    });
  });
}
