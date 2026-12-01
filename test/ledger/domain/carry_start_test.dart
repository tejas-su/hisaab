import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/month_start.dart';
import 'package:hisaab/core/time/pay_cycle.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:hisaab/core/time/pay_switch.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/ledger/domain/carry_start.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  const PayCycle cycle = PayCycle(start: CalendarDate(2026, 9, 4), end: CalendarDate(2026, 10, 3));

  CalendarDate resolve(Option<CalendarDate> firstLogged) => CarryStart.resolve(firstLogged: firstLogged, current: cycle);

  group('CarryStart.resolve (BR-26, D39, D238)', () {
    test('first entry saved before the cycle start gives the cycle start', () {
      expect(resolve(Option<CalendarDate>.of(const CalendarDate(2026, 8, 20))), const CalendarDate(2026, 9, 4));
    });

    test('first entry saved on the start day gives the cycle start', () {
      expect(resolve(Option<CalendarDate>.of(const CalendarDate(2026, 9, 4))), const CalendarDate(2026, 9, 4));
    });

    test('first entry saved mid-cycle gives the next payday', () {
      expect(resolve(Option<CalendarDate>.of(const CalendarDate(2026, 9, 10))), const CalendarDate(2026, 10, 4));
    });

    test('no entries gives the next payday', () {
      expect(resolve(const Option<CalendarDate>.none()), const CalendarDate(2026, 10, 4));
    });
  });

  group('CarryStart.countsFrom (BR-26)', () {
    Option<CalendarDate> countsFrom(CalendarDate start) => CarryStart.countsFrom(Option<CalendarDate>.of(start), cycle);

    test('a start before the cycle start counts from it', () {
      expect(countsFrom(const CalendarDate(2026, 8, 4)), const Option<CalendarDate>.of(CalendarDate(2026, 8, 4)));
      expect(countsFrom(const CalendarDate(2026, 9, 3)), const Option<CalendarDate>.of(CalendarDate(2026, 9, 3)));
    });

    test('the cycle that holds the start carries nothing', () {
      expect(countsFrom(const CalendarDate(2026, 9, 4)), const Option<CalendarDate>.none());
    });

    test('a start after the cycle start (the next payday, for a fresh install) carries nothing', () {
      expect(countsFrom(const CalendarDate(2026, 10, 4)), const Option<CalendarDate>.none());
    });

    test('no start carries nothing', () {
      expect(CarryStart.countsFrom(const Option<CalendarDate>.none(), cycle), const Option<CalendarDate>.none());
    });
  });
  group('CarryStart.normalised (BR-26, E193, D242)', () {
    Option<CalendarDate> normalised(
      Option<CalendarDate> start, {
      List<PaySwitch> switches = const <PaySwitch>[],
      Option<CalendarDate> firstLogged = const Option<CalendarDate>.none(),
    }) =>
        CarryStart.normalised(
          start,
          periods: const PeriodCalculator(),
          rule: const MonthlyOnDay(4),
          monthStart: MonthStart.payday,
          switches: switches,
          firstLogged: firstLogged,
        );

    test('a start on a payday stays', () {
      expect(normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 4))), const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)));
    });

    test('a start mid-cycle rounds up to the day after that cycle ends', () {
      expect(normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20))), const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)));
    });

    test('a start on a cycle\'s last day rounds up to the next day', () {
      expect(normalised(Option<CalendarDate>.of(const CalendarDate(2026, 10, 3))), const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)));
    });

    test('a start before a pay switch rounds up under the old rule (D140)', () {
      expect(
        normalised(Option<CalendarDate>.of(const CalendarDate(2026, 8, 20)),
            switches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 10, 20), from: MonthlyOnDay(15))]),
        const Option<CalendarDate>.of(CalendarDate(2026, 9, 15)),
      );
    });

    // why: 20 Sep sits in the cycle 4 Sep – 3 Oct (D242).
    test('a start mid-cycle rounds down when the first entry was saved before the holding start', () {
      expect(
        normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20)), firstLogged: Option<CalendarDate>.of(const CalendarDate(2026, 8, 25))),
        const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)),
      );
    });

    test('a start mid-cycle rounds down when the first entry was saved on the holding start', () {
      expect(
        normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20)), firstLogged: Option<CalendarDate>.of(const CalendarDate(2026, 9, 4))),
        const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)),
      );
    });

    test('a start mid-cycle rounds up when the first entry was saved after the holding start', () {
      expect(
        normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20)), firstLogged: Option<CalendarDate>.of(const CalendarDate(2026, 9, 5))),
        const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)),
      );
    });

    test('a start mid-cycle rounds up when nothing was ever saved', () {
      expect(
        normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 20)), firstLogged: const Option<CalendarDate>.none()),
        const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)),
      );
    });

    for (final CalendarDate first in const <CalendarDate>[CalendarDate(2026, 8, 1), CalendarDate(2026, 9, 4), CalendarDate(2026, 9, 30)]) {
      test('a start on a cycle start stays with the first entry saved on $first', () {
        expect(
          normalised(Option<CalendarDate>.of(const CalendarDate(2026, 9, 4)), firstLogged: Option<CalendarDate>.of(first)),
          const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)),
        );
      });
    }

    test('no start stays none', () {
      expect(normalised(const Option<CalendarDate>.none()), const Option<CalendarDate>.none());
    });
  });
}
