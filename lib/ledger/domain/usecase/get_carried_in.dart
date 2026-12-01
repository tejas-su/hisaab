import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/pay_rule.dart';
import '../../../core/time/pay_switch.dart';
import '../../../core/time/period_calculator.dart';
import '../../../core/usecases/use_case.dart';
import '../carry_start.dart';
import '../entities/budget_settings.dart';
import '../repository/ledger_repository.dart';

/// What [GetCarriedIn] needs: the balance up to the day [before], with the cycles cut by [rule]
/// and [switches] as Home cuts them.
final class CarryQuery extends Equatable {
  /// [switches] defaults to the stored [BudgetSettings.paySwitches]; a preview passes its own.
  CarryQuery({
    required this.before,
    required this.settings,
    required this.rule,
    required this.firstLogged,
    List<PaySwitch>? switches,
  }) : switches = switches ?? settings.paySwitches;

  /// The day the balance stops before: a cycle's start for `CF`, or the widget copy's window start.
  final CalendarDate before;

  /// The stored settings: the carry start and the month start.
  final BudgetSettings settings;

  /// The pay rule the cycles follow.
  final PayRule rule;

  /// The earlier pay rules, oldest first (BR-1a, D140).
  final List<PaySwitch> switches;

  /// The day the first entry was saved, which decides how a mid-cycle carry start rounds (D242).
  final Option<CalendarDate> firstLogged;

  @override
  List<Object?> get props => <Object?>[before, settings, rule, firstLogged, switches];
}

/// The balance carried in up to a day (SPEC BR-26): every entry from the carry start, moved to a
/// cycle start (E193, D242), up to the day before [CarryQuery.before], counted as BR-18's `H`.
///
/// Home, Spends and the widget all read `CF` through it, so the three can't disagree.
final class GetCarriedIn implements UseCase<Money, CarryQuery> {
  const GetCarriedIn({required this._ledger, required this._periods});

  final LedgerRepository _ledger;
  final PeriodCalculator _periods;

  /// Returns [Right] with the balance, [Money.zero] when no carry start is stored or it is not
  /// before [CarryQuery.before]; or [Left] with `DatabaseFailure` when the read fails.
  @override
  TaskEither<Failure, Money> call(CarryQuery params) => CarryStart.normalised(
    params.settings.carryStart,
    periods: _periods,
    rule: params.rule,
    monthStart: params.settings.monthStart,
    switches: params.switches,
    firstLogged: params.firstLogged,
  ).filter((CalendarDate start) => start.isBefore(params.before)).match(
    () => TaskEither<Failure, Money>.right(Money.zero),
    (CalendarDate start) => _ledger.balanceBetween(start, params.before),
  );
}
