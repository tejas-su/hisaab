import 'package:fpdart/fpdart.dart';

import '../../../core/time/calendar_date.dart';
import '../../../core/time/pay_switch.dart';
import '../mapper/pay_switch_mapper.dart';
import '../../../core/db/db_row.dart';
import '../../../core/db/db_schema.dart';
import '../../../core/errors/failure.dart';
import '../../../core/time/month_start.dart';
import '../../domain/entities/budget_settings.dart';
import '../../domain/repository/budget_settings_repository.dart';
import '../datasource/budget_settings_local_data_source.dart';

/// [BudgetSettingsRepository] over the `settings` table; missing keys fall back to defaults.
final class BudgetSettingsRepositoryImpl implements BudgetSettingsRepository {
  const BudgetSettingsRepositoryImpl({required this._settings});

  final BudgetSettingsLocalDataSource _settings;

  @override
  TaskEither<Failure, BudgetSettings> read() =>
      dbTask(() => _settings.values(<String>[SettingKeys.monthStart, SettingKeys.paySwitches, SettingKeys.carryStart])).chainEither(
        (Map<String, String> values) => _monthStart(values[SettingKeys.monthStart]).flatMap(
          (MonthStart monthStart) => PaySwitchMapper.fromText(values[SettingKeys.paySwitches]).flatMap(
            (List<PaySwitch> switches) => _carryStart(values[SettingKeys.carryStart]).map(
              (Option<CalendarDate> carryStart) =>
                  BudgetSettings(monthStart: monthStart, paySwitches: switches, carryStart: carryStart),
            ),
          ),
        ),
      );

  @override
  TaskEither<Failure, Unit> pinCarryStart(CalendarDate start) => dbTask(() async {
        await _settings.write(SettingKeys.carryStart, start.toIso());
        return unit;
      });

  static Either<Failure, Option<CalendarDate>> _carryStart(String? value) => value == null
      ? Either<Failure, Option<CalendarDate>>.right(const Option<CalendarDate>.none())
      : CalendarDate.parse(value).map(Option<CalendarDate>.of);

  @override
  TaskEither<Failure, bool> installLineSeen() => dbTask(() => _settings.values(<String>[SettingKeys.installLineSeen]))
      .map((Map<String, String> values) => values[SettingKeys.installLineSeen] == _seen);

  @override
  TaskEither<Failure, Unit> markInstallLineSeen() => dbTask(() async {
        await _settings.write(SettingKeys.installLineSeen, _seen);
        return unit;
      });

  static const String _seen = '1';

  // why: one key holds the whole list, so a change reads it, appends and writes it back.
  @override
  TaskEither<Failure, Unit> addPaySwitch(PaySwitch change) => read().flatMap(
        (BudgetSettings settings) => dbTask(() async {
          await _settings.write(SettingKeys.paySwitches, PaySwitchMapper.toText(<PaySwitch>[...settings.paySwitches, change]));
          return unit;
        }),
      );

  static Either<Failure, MonthStart> _monthStart(String? value) => switch (value) {
        null || MonthStartValues.payday => Either<Failure, MonthStart>.right(MonthStart.payday),
        MonthStartValues.firstOfMonth => Either<Failure, MonthStart>.right(MonthStart.firstOfMonth),
        _ => Either<Failure, MonthStart>.left(InvalidDataFailure('Unknown month start "$value"')),
      };
}
