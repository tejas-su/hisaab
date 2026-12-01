import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/pay_cycle.dart';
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
}
