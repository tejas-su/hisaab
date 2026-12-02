import 'package:hisaab/backup/data/datasource/backup_local_data_source.dart';
import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/settings/data/datasource/preferences_local_data_source.dart';
import 'package:hisaab/settings/data/repository/app_preferences_repository_impl.dart';
import 'package:hisaab/settings/domain/entities/theme_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late AppPreferencesRepositoryImpl repository;

  setUp(() async {
    database = await openTestDatabase();
    repository = AppPreferencesRepositoryImpl(preferences: SqflitePreferencesLocalDataSource(database));
  });

  group('AppPreferencesRepositoryImpl', () {
    test('a fresh install has not finished onboarding and has no draft', () async {
      expect(await repository.onboardingDone().run(), Either<Failure, bool>.right(false));
      expect(await repository.onboardingDraft().run(), Either<Failure, Option<String>>.right(const Option<String>.none()));
    });

    test('saves and replaces the draft (FR-ON-6)', () async {
      await repository.saveOnboardingDraft('{"step":"income"}').run();
      await repository.saveOnboardingDraft('{"step":"bills"}').run();
      expect(await repository.onboardingDraft().run(),
          Either<Failure, Option<String>>.right(const Option<String>.of('{"step":"bills"}')));
    });

    test('finishing onboarding sets the flag and clears the draft', () async {
      await repository.saveOnboardingDraft('{"step":"bills"}').run();
      expect(await repository.markOnboardingDone().run(), Either<Failure, Unit>.right(unit));
      expect(await repository.onboardingDone().run(), Either<Failure, bool>.right(true));
      expect(await repository.onboardingDraft().run(), Either<Failure, Option<String>>.right(const Option<String>.none()));
    });

    test('bill reminders were never asked about on a fresh install (spec §6)', () async {
      expect(await repository.billRemindersChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.none()));
    });

    test('remembers yes, and then no, to bill reminders', () async {
      expect(await repository.saveBillRemindersChoice(remind: true).run(), Either<Failure, Unit>.right(unit));
      expect(await repository.billRemindersChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.of(true)));
      await repository.saveBillRemindersChoice(remind: false).run();
      expect(await repository.billRemindersChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.of(false)));
    });

    test('daily nudges were never asked about on a fresh install (BR-22.8)', () async {
      expect(await repository.nudgeChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.none()));
    });

    test('remembers yes, and then no, to daily nudges', () async {
      expect(await repository.saveNudgeChoice(on: true).run(), Either<Failure, Unit>.right(unit));
      expect(await repository.nudgeChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.of(true)));
      await repository.saveNudgeChoice(on: false).run();
      expect(await repository.nudgeChoice().run(), Either<Failure, Option<bool>>.right(const Option<bool>.of(false)));
    });

    test('the look matches the phone on a fresh install (FR-SE-3)', () async {
      expect(await repository.themeChoice().run(), Either<Failure, ThemeChoice>.right(ThemeChoice.matchPhone));
    });

    test('remembers each look, and the last one wins', () async {
      for (final ThemeChoice choice in ThemeChoice.values.reversed) {
        expect(await repository.saveThemeChoice(choice).run(), Either<Failure, Unit>.right(unit));
        expect(await repository.themeChoice().run(), Either<Failure, ThemeChoice>.right(choice));
      }
    });

    test('an unknown stored look falls back to matching the phone', () async {
      await SqflitePreferencesLocalDataSource(database).write(SettingKeys.themeMode, 'sepia');
      expect(await repository.themeChoice().run(), Either<Failure, ThemeChoice>.right(ThemeChoice.matchPhone));
    });

    test('no update was declined on a fresh install (D248)', () async {
      expect(await repository.declinedUpdate().run(), Either<Failure, Option<int>>.right(const Option<int>.none()));
    });

    test('remembers the declined build, and the last one wins', () async {
      expect(await repository.saveDeclinedUpdate(5).run(), Either<Failure, Unit>.right(unit));
      expect(await repository.declinedUpdate().run(), Either<Failure, Option<int>>.right(const Option<int>.of(5)));
      await repository.saveDeclinedUpdate(6).run();
      expect(await repository.declinedUpdate().run(), Either<Failure, Option<int>>.right(const Option<int>.of(6)));
    });

    test('a declined build that is not a number reads as none', () async {
      await SqflitePreferencesLocalDataSource(database).write(SettingKeys.updateDeclined, 'five');
      expect(await repository.declinedUpdate().run(), Either<Failure, Option<int>>.right(const Option<int>.none()));
    });

    test('the declined build stays on this phone and is not backed up (D248)', () {
      expect(SqfliteBackupLocalDataSource.localSettings, contains(SettingKeys.updateDeclined));
    });

    test('a healthy database did not start fresh (D249)', () async {
      expect(await repository.startedFresh().run(), Either<Failure, bool>.right(false));
    });

    test('a database set aside as damaged started fresh (D249)', () async {
      await SqflitePreferencesLocalDataSource(database).write(SettingKeys.startedFresh, '1');
      expect(await repository.startedFresh().run(), Either<Failure, bool>.right(true));
    });

    test('an unreadable stored value becomes InvalidDataFailure', () async {
      await database.db.execute(
        "INSERT INTO ${Tables.settings} (${SettingsColumns.key}, ${SettingsColumns.value}) VALUES (?, X'01')",
        <Object?>[SettingKeys.onboardingDraft],
      );
      expect((await repository.onboardingDraft().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });

    test('database errors become DatabaseFailure', () async {
      await database.close();
      expect((await repository.onboardingDone().run()).getLeft().toNullable(), isA<DatabaseFailure>());
      expect((await repository.markOnboardingDone().run()).getLeft().toNullable(), isA<DatabaseFailure>());
      expect((await repository.saveOnboardingDraft('{}').run()).getLeft().toNullable(), isA<DatabaseFailure>());
      expect((await repository.themeChoice().run()).getLeft().toNullable(), isA<DatabaseFailure>());
      expect((await repository.saveThemeChoice(ThemeChoice.dark).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
