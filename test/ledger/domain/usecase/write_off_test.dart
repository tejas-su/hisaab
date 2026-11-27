import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/ledger/split_dinner.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

typedef _Share = ({int entryId, int personId, Money amount});

void main() {
  late SplitDinner story;
  late WriteOff writeOff;
  late int rahulId;

  setUp(() async {
    story = SplitDinner();
    writeOff = WriteOff(shares: story.shares);
    rahulId = (await story.split())[0];
  });

  tearDown(() => story.dispose());

  Future<PersonBalance> rahul() async =>
      (await story.balances()).firstWhere((PersonBalance b) => b.person.id == rahulId);

  Future<Either<Failure, WriteOffOutcome>> run() async => writeOff(await rahul()).run();

  group('WriteOff', () {
    test('Won\'t pay deletes Rahul\'s whole ₹600 share and keeps the old amount for Undo', () async {
      final WriteOffOutcome outcome = (await run()).getOrElse((Failure f) => fail(f.message));
      expect(outcome.person.name, 'Rahul');
      expect(outcome.amount, Money.fromMajor(600));
      expect(outcome.previous, <_Share>[(entryId: SplitDinner.dinner.id, personId: rahulId, amount: Money.fromMajor(600))]);
      expect(story.shares.setShareAmountsCalls.single, <_Share>[
        (entryId: SplitDinner.dinner.id, personId: rahulId, amount: Money.zero),
      ]);
      expect((await story.balances()).map((PersonBalance b) => b.person.name), <String>['Amit', 'Priya']);
    });

    test('the dinner\'s your part grows to ₹1,200 and today\'s hero falls', () async {
      final CycleSummary before = await story.summary();
      await run();
      expect(story.ledger.entries.firstWhere((Entry e) => e.id == SplitDinner.dinner.id).amount, Money.fromMajor(1200));
      expect((await story.summary()).safeToday < before.safeToday, isTrue);
    });

    test('newest first: a payback cleared the older lunch, so only what is left of the dinner goes', () async {
      final Entry lunch = Entry(
        id: 501,
        amount: Money.fromMajor(300),
        kind: EntryKind.spent,
        categoryId: 1,
        date: const CalendarDate(2026, 10, 20),
        createdAt: WorkedExample.now,
      );
      story.ledger.entries.add(lunch);
      await story.shares.setShares(lunch.id, <EntryShare>[EntryShare(personId: rahulId, amount: Money.fromMajor(300))]).run();
      await story.shares.addPayback(rahulId, Money.fromMajor(400), WorkedExample.today).run();
      final WriteOffOutcome outcome = (await run()).getOrElse((Failure f) => fail(f.message));
      expect(outcome.amount, Money.fromMajor(500));
      expect(outcome.previous, <_Share>[(entryId: SplitDinner.dinner.id, personId: rahulId, amount: Money.fromMajor(600))]);
      expect(story.shares.setShareAmountsCalls.single, <_Share>[
        (entryId: SplitDinner.dinner.id, personId: rahulId, amount: Money.fromMajor(100)),
      ]);
    });

    test('passes a database failure through', () async {
      final PersonBalance balance = await rahul();
      story.shares.failure = DatabaseFailure('disk');
      expect((await writeOff(balance).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
