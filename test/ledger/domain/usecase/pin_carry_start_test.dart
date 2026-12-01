import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/pay_cycle.dart';
import 'package:hisaab/ledger/domain/entities/entry.dart';
import 'package:hisaab/ledger/domain/entities/entry_kind.dart';
import 'package:hisaab/ledger/domain/usecase/pin_carry_start.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fakes/fake_budget_settings_repository.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fixtures/ledger/categories.dart';

void main() {
  const PayCycle september = PayCycle(start: CalendarDate(2026, 9, 4), end: CalendarDate(2026, 10, 3));
  const PayCycle october = PayCycle(start: CalendarDate(2026, 10, 4), end: CalendarDate(2026, 11, 3));

  late FakeLedgerRepository ledger;
  late FakeBudgetSettingsRepository settings;
  late PinCarryStart pin;

  setUp(() {
    ledger = FakeLedgerRepository(<Entry>[
      Entry(
        id: 1,
        amount: Money.fromMajor(100),
        kind: EntryKind.spent,
        categoryId: SeedCategoryIds.food,
        date: const CalendarDate(2026, 8, 20),
        createdAt: DateTime(2026, 8, 20, 9),
      ),
    ]);
    settings = FakeBudgetSettingsRepository();
    pin = PinCarryStart(ledger: ledger, settings: settings);
  });
  tearDown(() => ledger.dispose());

  group('PinCarryStart (BR-26, D238)', () {
    test('writes once and never overwrites', () async {
      expect(await pin(september).run(), Either<Failure, Unit>.right(unit));
      expect(settings.settings.carryStart, const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)));

      expect(await pin(october).run(), Either<Failure, Unit>.right(unit));
      expect(settings.settings.carryStart, const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)));
    });

    test('a failed settings read is returned and nothing is written', () async {
      settings.failure = DatabaseFailure('x');
      expect((await pin(september).run()).isLeft(), isTrue);
      expect(settings.settings.carryStart, const Option<CalendarDate>.none());
    });
  });
}
