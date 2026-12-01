import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:hisaab/core/time/pay_switch.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/ledger/ledger.dart';

import '../../../helpers/fakes/fake_ledger_repository.dart';

void main() {
  late FakeLedgerRepository ledger;
  late GetCarriedIn getCarriedIn;

  setUp(() {
    ledger = FakeLedgerRepository();
    getCarriedIn = GetCarriedIn(ledger: ledger, periods: const PeriodCalculator());
  });

  tearDown(() => ledger.dispose());

  void add(int rupees, CalendarDate date, EntryKind kind) => ledger.entries.add(
        Entry(
          id: 100 + ledger.entries.length,
          amount: Money.fromMajor(rupees),
          kind: kind,
          categoryId: 1,
          date: date,
          createdAt: DateTime(date.year, date.month, date.day, 12),
        ),
      );

  // why: September (payday the 4th) leaves 45,000 − 39,600 − 1,000 = 4,400; October's 45,000 is after it.
  void addSeptemberAndOctober() {
    add(45000, const CalendarDate(2026, 9, 4), EntryKind.got);
    add(1000, const CalendarDate(2026, 9, 10), EntryKind.saved);
    add(39600, const CalendarDate(2026, 9, 15), EntryKind.spent);
    add(45000, const CalendarDate(2026, 10, 4), EntryKind.got);
  }

  Future<Money> carried(
    Option<CalendarDate> start, {
    CalendarDate before = const CalendarDate(2026, 10, 4),
    List<PaySwitch>? switches,
    Option<CalendarDate> firstLogged = const Option<CalendarDate>.none(),
  }) async =>
      (await getCarriedIn(
        CarryQuery(
          before: before,
          settings: BudgetSettings(carryStart: start),
          rule: const MonthlyOnDay(4),
          firstLogged: firstLogged,
          switches: switches,
        ),
      ).run())
          .getOrElse((Failure failure) => fail(failure.message));

  group('GetCarriedIn (BR-26)', () {
    test('counts every entry from the carry start up to the day before', () async {
      addSeptemberAndOctober();
      expect(await carried(Option<CalendarDate>.of(const CalendarDate(2026, 9, 4))), Money.fromMajor(4400));
    });

    test('runs on over every earlier cycle', () async {
      addSeptemberAndOctober();
      expect(
        await carried(Option<CalendarDate>.of(const CalendarDate(2026, 9, 4)), before: const CalendarDate(2026, 11, 4)),
        Money.fromMajor(49400),
      );
    });

    test('is ₹0 with no carry start stored', () async {
      addSeptemberAndOctober();
      expect(await carried(const Option<CalendarDate>.none()), Money.zero);
    });

    test('is ₹0 in the cycle that starts on the carry start', () async {
      addSeptemberAndOctober();
      expect(await carried(Option<CalendarDate>.of(const CalendarDate(2026, 10, 4))), Money.zero);
    });

    test('a mid-cycle carry start rounds up, so September is left out (E193, D241)', () async {
      addSeptemberAndOctober();
      expect(await carried(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20))), Money.zero);
      expect(
        await carried(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20)), before: const CalendarDate(2026, 11, 4)),
        Money.fromMajor(45000),
      );
    });

    test('cuts cycles by the switches it is given, not only the stored ones (a preview)', () async {
      addSeptemberAndOctober();
      // why: a carry start of 15 Sep is mid-cycle under the 4th alone, but a payday under a switch
      // from the 15th made on 20 Sep: 45,000 on 4 Oct less the 39,600 spent on 15 Sep is 5,400.
      expect(
        await carried(Option<CalendarDate>.of(const CalendarDate(2026, 9, 15)), before: const CalendarDate(2026, 11, 4)),
        Money.fromMajor(45000),
        reason: 'stored switches: 15 Sep is mid-cycle and rounds up to 4 Oct',
      );
      expect(
        await carried(
          Option<CalendarDate>.of(const CalendarDate(2026, 9, 15)),
          before: const CalendarDate(2026, 11, 4),
          switches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 9, 20), from: MonthlyOnDay(15))],
        ),
        Money.fromMajor(5400),
        reason: 'with the switch: 15 Sep is a payday under the old rule, so it stays',
      );
    });

    test('a query with no switches given uses the stored ones, so it equals one given them', () {
      final BudgetSettings settings = BudgetSettings(
        paySwitches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 9, 20), from: MonthlyOnDay(15))],
        carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 9, 4)),
      );
      CarryQuery query({List<PaySwitch>? switches}) =>
          CarryQuery(
            before: const CalendarDate(2026, 10, 4),
            settings: settings,
            rule: const MonthlyOnDay(4),
            firstLogged: const Option<CalendarDate>.none(),
            switches: switches,
          );

      expect(query(), query(switches: settings.paySwitches));
      expect(query(), isNot(query(switches: const <PaySwitch>[])));
    });

    test('returns the read\'s DatabaseFailure', () async {
      ledger.failure = DatabaseFailure('read');
      final Either<Failure, Money> result = await getCarriedIn(
        CarryQuery(
          before: const CalendarDate(2026, 10, 4),
          settings: BudgetSettings(carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 9, 4))),
          rule: const MonthlyOnDay(4),
          firstLogged: const Option<CalendarDate>.none(),
        ),
      ).run();
      expect(result.getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
