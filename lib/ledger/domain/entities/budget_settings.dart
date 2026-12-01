import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/time/calendar_date.dart';
import '../../../core/time/month_start.dart';
import '../../../core/time/pay_switch.dart';

/// The ledger-owned settings that change the cycle maths (DECISIONS D20). Keep-aside is no
/// longer a setting: `K` is computed from savings (D120).
final class BudgetSettings extends Equatable {
  const BudgetSettings({
    this.monthStart = MonthStart.payday,
    this.paySwitches = const <PaySwitch>[],
    this.carryStart = const Option<CalendarDate>.none(),
  });

  /// Whether cycles follow payday (default) or the calendar month (SPEC BR-1).
  final MonthStart monthStart;

  /// The earlier pay rules, oldest first, so a changed payday bridges its cycle (BR-1a, D140).
  final List<PaySwitch> paySwitches;

  /// The day from which balances carry into the pool; none until Home first loads (BR-26, D238).
  final Option<CalendarDate> carryStart;

  @override
  List<Object?> get props => <Object?>[monthStart, paySwitches, carryStart];
}
