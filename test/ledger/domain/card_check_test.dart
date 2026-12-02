import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  final RecurringRule card = RecurringRule(
    id: 9,
    label: 'Credit card',
    amount: Money.fromMajor(8000),
    kind: EntryKind.spent,
    categoryId: 12,
    schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 5, 26)),
    nextDue: const CalendarDate(2026, 5, 26),
    amountMode: AmountMode.card,
  );
  final RecurringRule limited = card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000)));

  Entry paid(int id, int month, {int rupees = 8000, bool full = true, bool onTime = true, int day = 26, int? recurringId = 9}) => Entry(
        id: id,
        amount: Money.fromMajor(rupees),
        kind: EntryKind.cardPaid,
        categoryId: 12,
        date: CalendarDate(2026, month, day),
        createdAt: DateTime(2026, month, day, 9),
        recurringId: recurringId,
        card: Option<CardAnswers>.of(CardAnswers(paidInFull: full, onTime: onTime)),
      );

  CardCheck checkOf(List<Entry> entries, {RecurringRule? rule}) =>
      CardCheck.of(card: rule ?? card, entries: entries).getOrElse(() => fail('expected a check'));

  group('CardCheck (BR-27)', () {
    test('none without an answered payment of this card (E203)', () {
      final Entry unanswered = Entry(
        id: 1,
        amount: Money.fromMajor(8000),
        kind: EntryKind.cardPaid,
        categoryId: 12,
        date: const CalendarDate(2026, 9, 26),
        createdAt: DateTime(2026, 9, 26),
        recurringId: 9,
      );
      expect(CardCheck.of(card: card, entries: <Entry>[unanswered, paid(2, 9, recurringId: 4)]), const Option<CardCheck>.none());
    });

    test('counts paid in full and on time over the window, oldest first', () {
      final CardCheck check = checkOf(<Entry>[
        paid(1, 5),
        paid(2, 6),
        paid(3, 7, full: false),
        paid(4, 8),
        paid(5, 9),
        paid(6, 10),
      ]);
      expect(check.count, 6);
      expect(check.paidInFull, 5);
      expect(check.onTime, 6);
      expect(check.answers.map((CardAnswers a) => a.paidInFull), <bool>[true, true, false, true, true, true]);
      expect(check.tip, CardTip.allGood);
    });

    test('only the newest 6 count, whatever order they come in (E204)', () {
      final CardCheck check = checkOf(<Entry>[
        paid(7, 10),
        paid(1, 3, full: false, onTime: false),
        paid(2, 4),
        paid(3, 5),
        paid(4, 6),
        paid(5, 7),
        paid(6, 8),
      ]);
      expect(check.count, 6);
      expect(check.paidInFull, 6);
      expect(check.onTime, 6);
    });

    test('a late newest bill wins the tip over a part payment (tip 1)', () {
      expect(checkOf(<Entry>[paid(1, 9), paid(2, 10, full: false, onTime: false)]).tip, CardTip.late);
    });

    test('a part newest bill gives the interest tip (tip 2)', () {
      expect(checkOf(<Entry>[paid(1, 9, onTime: false), paid(2, 10, full: false)]).tip, CardTip.part);
    });

    test('limit used comes from the newest bill paid in full, floored', () {
      final CardCheck check = checkOf(<Entry>[paid(1, 9, rupees: 8999), paid(2, 10, rupees: 2000, full: false)], rule: limited);
      expect(check.limitBill, Option<Money>.of(Money.fromMajor(8999)));
      expect(check.limitUsedPercent, const Option<int>.of(8));
    });

    test('over 30% of the limit gives the limit tip (tip 3)', () {
      final CardCheck check = checkOf(<Entry>[paid(1, 10, rupees: 31000)], rule: limited);
      expect(check.limitUsedPercent, const Option<int>.of(31));
      expect(check.tip, CardTip.highUse);
    });

    test('exactly 30% is still all good', () {
      expect(checkOf(<Entry>[paid(1, 10, rupees: 30000)], rule: limited).tip, CardTip.allGood);
    });

    test('a bill above the limit reads over 100 (E206)', () {
      expect(checkOf(<Entry>[paid(1, 10, rupees: 120000)], rule: limited).limitUsedPercent, const Option<int>.of(120));
    });

    test('no limit use without a limit, or without a bill paid in full (E205)', () {
      expect(checkOf(<Entry>[paid(1, 10)]).limitUsedPercent, const Option<int>.none());
      final CardCheck partOnly = checkOf(<Entry>[paid(1, 10, full: false)], rule: limited);
      expect(partOnly.limitUsedPercent, const Option<int>.none());
      expect(partOnly.limitBill, const Option<Money>.none());
    });

    test('a tie on date puts the higher id last', () {
      final CardCheck check = checkOf(<Entry>[paid(2, 10, full: false), paid(1, 10)]);
      expect(check.answers.last.paidInFull, isFalse);
      expect(check.tip, CardTip.part);
    });
  });
}
