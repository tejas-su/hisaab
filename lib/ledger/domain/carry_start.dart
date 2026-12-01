import 'package:fpdart/fpdart.dart';

import '../../core/time/calendar_date.dart';
import '../../core/time/pay_cycle.dart';

/// Where carried balances start (SPEC BR-26, DECISIONS D238).
abstract final class CarryStart {
  /// The day carried balances start from, given the day of the first saved entry.
  ///
  /// When [firstLogged] is on or before the current cycle's start, the current cycle was tracked
  /// in full, so it is the cycle start (the D39 rule). Otherwise, and for a fresh install, it is
  /// the next payday, so a partly tracked cycle never carries a guess.
  static CalendarDate resolve({
    required Option<CalendarDate> firstLogged,
    required PayCycle current,
  }) => firstLogged.match(
    () => current.end.addDays(1),
    (CalendarDate first) =>
        first.isAfter(current.start) ? current.end.addDays(1) : current.start,
  );
}
