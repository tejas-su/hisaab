import 'package:fpdart/fpdart.dart';

import '../../../core/db/db_row.dart';
import '../../../core/db/db_schema.dart';
import '../../../core/errors/failure.dart';
import '../../domain/entities/theme_choice.dart';
import '../../domain/repository/app_preferences_repository.dart';
import '../datasource/preferences_local_data_source.dart';

/// [AppPreferencesRepository] over the `settings` table.
final class AppPreferencesRepositoryImpl implements AppPreferencesRepository {
  const AppPreferencesRepositoryImpl({required this._preferences});

  final PreferencesLocalDataSource _preferences;

  @override
  TaskEither<Failure, bool> onboardingDone() => dbTask(() => _preferences.read(SettingKeys.onboardingDone))
      .map((String? value) => value == SqflitePreferencesLocalDataSource.done);

  @override
  TaskEither<Failure, Unit> markOnboardingDone() => dbTask(() async {
        await _preferences.markOnboardingDone();
        return unit;
      });

  @override
  TaskEither<Failure, Option<String>> onboardingDraft() =>
      dbTask(() => _preferences.read(SettingKeys.onboardingDraft)).map(Option<String>.fromNullable);

  @override
  TaskEither<Failure, Unit> saveOnboardingDraft(String json) => dbTask(() async {
        await _preferences.write(SettingKeys.onboardingDraft, json);
        return unit;
      });

  @override
  TaskEither<Failure, Option<bool>> billRemindersChoice() => dbTask(() => _preferences.read(SettingKeys.billReminders))
      .map((String? value) => Option<String>.fromNullable(value).map((String stored) => stored == _yes));

  @override
  TaskEither<Failure, Unit> saveBillRemindersChoice({required bool remind}) => dbTask(() async {
        await _preferences.write(SettingKeys.billReminders, remind ? _yes : _no);
        return unit;
      });

  @override
  TaskEither<Failure, Option<bool>> nudgeChoice() => dbTask(() => _preferences.read(SettingKeys.nudges))
      .map((String? value) => Option<String>.fromNullable(value).map((String stored) => stored == _yes));

  @override
  TaskEither<Failure, Unit> saveNudgeChoice({required bool on}) => dbTask(() async {
        await _preferences.write(SettingKeys.nudges, on ? _yes : _no);
        return unit;
      });

  @override
  TaskEither<Failure, ThemeChoice> themeChoice() => dbTask(() => _preferences.read(SettingKeys.themeMode))
      .map((String? stored) => ThemeChoice.values.firstWhere((ThemeChoice choice) => choice.name == stored, orElse: () => ThemeChoice.matchPhone));

  @override
  TaskEither<Failure, Unit> saveThemeChoice(ThemeChoice choice) => dbTask(() async {
        // why: the enum's name is the stored value, so renaming a value needs a migration.
        await _preferences.write(SettingKeys.themeMode, choice.name);
        return unit;
      });

  @override
  TaskEither<Failure, bool> startedFresh() =>
      dbTask(() => _preferences.read(SettingKeys.startedFresh)).map((String? value) => value == _yes);

  @override
  TaskEither<Failure, Option<int>> declinedUpdate() => dbTask(() => _preferences.read(SettingKeys.updateDeclined))
      .map((String? stored) => Option<String>.fromNullable(stored).flatMap((String value) => Option<int>.fromNullable(int.tryParse(value))));

  @override
  TaskEither<Failure, Unit> saveDeclinedUpdate(int versionCode) => dbTask(() async {
        await _preferences.write(SettingKeys.updateDeclined, '$versionCode');
        return unit;
      });

  static const String _yes = '1';
  static const String _no = '0';
}
