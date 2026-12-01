import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/pay_cycle.dart';
import '../../../core/usecases/use_case.dart';
import '../carry_start.dart';
import '../entities/budget_settings.dart';
import '../repository/budget_settings_repository.dart';
import '../repository/ledger_repository.dart';

/// Stores the carry start the first time Home loads, and never again (BR-26, D238).
final class PinCarryStart implements UseCase<Unit, PayCycle> {
  const PinCarryStart({required this._ledger, required this._settings});

  final LedgerRepository _ledger;
  final BudgetSettingsRepository _settings;

  /// Pins [CarryStart.resolve] for the [params] cycle unless one is already stored.
  ///
  /// Returns [Right] with [unit] (also when it did nothing), or [Left] with `DatabaseFailure` or
  /// `InvalidDataFailure` when a read or the write fails.
  @override
  TaskEither<Failure, Unit> call(PayCycle params) => _settings.read().flatMap(
    (BudgetSettings settings) => settings.carryStart.isSome()
        ? TaskEither<Failure, Unit>.right(unit)
        : _ledger.firstLoggedOn().flatMap(
            (Option<CalendarDate> first) => _settings.pinCarryStart(
              CarryStart.resolve(firstLogged: first, current: params),
            ),
          ),
  );
}
