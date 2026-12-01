import 'package:fpdart/fpdart.dart';

import '../../core/time/calendar_date.dart';
import '../../core/time/month_start.dart';
import '../../core/time/pay_cycle.dart';
import '../../core/time/pay_rule.dart';
import '../../core/time/pay_switch.dart';
import '../../core/time/period_calculator.dart';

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

  /// [start] moved to a cycle start (E193, D242), the cycles cut by [rule], [monthStart] and
  /// [switches] as [PeriodCalculator.cycleFor] cuts them.
  ///
  /// A start that is the start of the cycle holding it stays. A start that falls mid-cycle (after a
  /// payday change, BR-1a) rounds down to that cycle's start when [firstLogged] is on or before it,
  /// since the cycle was tracked in full (the D39 rule). Otherwise, and when nothing was ever saved,
  /// it rounds up to the day after that cycle ends, so the install cycle, now part of a longer
  /// bridge, still never carries (D238). Returns [None] when no carry start is stored.
  static Option<CalendarDate> normalised(
    Option<CalendarDate> start, {
    required PeriodCalculator periods,
    required PayRule rule,
    required MonthStart monthStart,
    required List<PaySwitch> switches,
    required Option<CalendarDate> firstLogged,
  }) => start.map((CalendarDate day) {
    final PayCycle holding = periods.cycleFor(today: day, rule: rule, monthStart: monthStart, switches: switches);
    final bool tracked = firstLogged.filter((CalendarDate first) => !first.isAfter(holding.start)).isSome();
    return holding.start == day || tracked ? holding.start : holding.end.addDays(1);
  });

  /// The day `CF` counts from for [cycle], given the carry start [start] (already
  /// [normalised] to a cycle start, E193).
  ///
  /// Returns [Some] with [start] only when it is strictly before [cycle]'s start; [None] when no
  /// carry start is stored or [cycle] is the one that holds it or an earlier one, so `CF` is ₹0.
  static Option<CalendarDate> countsFrom(
    Option<CalendarDate> start,
    PayCycle cycle,
  ) => start.filter((CalendarDate day) => day.isBefore(cycle.start));
}
