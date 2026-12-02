import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  final RecurringRule card = RecurringRule(
    id: 9,
    label: 'Credit card',
    amount: Money.fromMajor(8000),
    kind: EntryKind.spent,
    categoryId: 12,
    schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 9, 26)),
    nextDue: const CalendarDate(2026, 9, 26),
    amountMode: AmountMode.card,
  );

  Entry paid(int id, CalendarDate date, {bool full = true}) => Entry(
        id: id,
        amount: Money.fromMajor(8000),
        kind: EntryKind.cardPaid,
        categoryId: 12,
        date: date,
        createdAt: DateTime(date.year, date.month, date.day, 9),
        recurringId: 9,
        card: Option<CardAnswers>.of(CardAnswers(paidInFull: full, onTime: true)),
      );

  Future<Either<Failure, Option<CardCheck>>> checkOf(FakeLedgerRepository ledger) =>
      GetCardCheck(ledger: ledger, clock: FakeClock(WorkedExample.now))(card).run();

  group('GetCardCheck (BR-27)', () {
    test('checks the card\'s answered payments of the last 366 days', () async {
      final CalendarDate today = WorkedExample.today;
      final FakeLedgerRepository ledger = FakeLedgerRepository(<Entry>[
        paid(1, today.addDays(-367), full: false),
        paid(2, today.addDays(-366)),
        paid(3, today.addDays(-30)),
      ]);
      addTearDown(ledger.dispose);
      final Option<CardCheck> check = (await checkOf(ledger)).getOrElse((Failure f) => fail(f.message));
      expect(check.map((CardCheck c) => (c.count, c.paidInFull)), const Option<(int, int)>.of((2, 2)));
    });

    test('none when the card was never paid with answers', () async {
      final FakeLedgerRepository ledger = FakeLedgerRepository();
      addTearDown(ledger.dispose);
      expect((await checkOf(ledger)).getOrElse((Failure f) => fail(f.message)), const Option<CardCheck>.none());
    });

    test('a failed read is a Left', () async {
      final FakeLedgerRepository ledger = FakeLedgerRepository()..failure = DatabaseFailure('disk');
      addTearDown(ledger.dispose);
      expect((await checkOf(ledger)).isLeft(), isTrue);
    });
  });
}
