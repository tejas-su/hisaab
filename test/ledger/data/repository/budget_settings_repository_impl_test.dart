import 'package:hisaab/core/db/app_database.dart';
import 'package:hisaab/core/db/db_schema.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/month_start.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:hisaab/core/time/pay_switch.dart';
import 'package:hisaab/ledger/data/datasource/budget_settings_local_data_source.dart';
import 'package:hisaab/ledger/data/repository/budget_settings_repository_impl.dart';
import 'package:hisaab/ledger/domain/entities/budget_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late BudgetSettingsRepositoryImpl repository;

  setUp(() async {
    database = await openTestDatabase();
    repository = BudgetSettingsRepositoryImpl(settings: SqfliteBudgetSettingsLocalDataSource(database));
  });

  Future<void> store(String key, String value) => database.db.insert(
        Tables.settings,
        <String, Object?>{SettingsColumns.key: key, SettingsColumns.value: value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  group('BudgetSettingsRepositoryImpl', () {
    test('a fresh install follows payday', () async {
      expect(await repository.read().run(), Either<Failure, BudgetSettings>.right(const BudgetSettings()));
    });

    test('reads month start on the 1st', () async {
      await store(SettingKeys.monthStart, MonthStartValues.firstOfMonth);
      expect(
        await repository.read().run(),
        Either<Failure, BudgetSettings>.right(const BudgetSettings(monthStart: MonthStart.firstOfMonth)),
      );
    });

    test('defaults a missing month start to payday', () async {
      await database.db.delete(Tables.settings);
      expect((await repository.read().run()).map((BudgetSettings s) => s.monthStart),
          Either<Failure, MonthStart>.right(MonthStart.payday));
    });

    final List<(String, String, String)> bad = <(String, String, String)>[
      ('an unknown month start', SettingKeys.monthStart, 'tuesday'),
    ];
    for (final (String name, String key, String value) in bad) {
      test('returns InvalidDataFailure for $name', () async {
        await store(key, value);
        expect((await repository.read().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
      });
    }

    test('returns DatabaseFailure when the database is closed', () async {
      await database.close();
      expect((await repository.read().run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('BudgetSettingsRepositoryImpl pay switches (D140)', () {
    const PaySwitch first = PaySwitch(on: CalendarDate(2026, 10, 26), from: MonthlyOnDay(4));
    const PaySwitch second = PaySwitch(on: CalendarDate(2026, 11, 10), from: MonthlyOnDay(25));

    List<PaySwitch> switches(Either<Failure, BudgetSettings> read) =>
        read.getOrElse((Failure f) => fail('unexpected $f')).paySwitches;

    test('a fresh install has none', () async {
      expect(switches(await repository.read().run()), isEmpty);
    });

    test('appends each switch in order', () async {
      await repository.addPaySwitch(first).run();
      await repository.addPaySwitch(second).run();
      expect(switches(await repository.read().run()), <PaySwitch>[first, second]);
    });

    test('an unreadable stored value is InvalidDataFailure', () async {
      await store(SettingKeys.paySwitches, 'garbage');
      expect((await repository.read().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
      expect((await repository.addPaySwitch(first).run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });

    test('a failed write is DatabaseFailure', () async {
      await database.db.close();
      expect((await repository.addPaySwitch(first).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('BudgetSettingsRepositoryImpl carry start (BR-26, D238)', () {
    test('is unset on a fresh install', () async {
      expect((await repository.read().run()).getOrElse((Failure f) => fail('$f')).carryStart, const Option<CalendarDate>.none());
    });

    test('pinning stores the day and reads it back', () async {
      await repository.pinCarryStart(const CalendarDate(2026, 10, 4)).run();
      expect(
        (await repository.read().run()).getOrElse((Failure f) => fail('$f')).carryStart,
        const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)),
      );
    });

    test('an unreadable stored day is InvalidDataFailure', () async {
      await store(SettingKeys.carryStart, 'garbage');
      expect((await repository.read().run()).getLeft().toNullable(), isA<InvalidDataFailure>());
    });

    test('a failed write is DatabaseFailure', () async {
      await database.db.close();
      expect((await repository.pinCarryStart(const CalendarDate(2026, 10, 4)).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}
