import 'dart:async';

import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/settings/presentation/bloc/bill_sheet_bloc.dart';
import 'package:hisaab/settings/presentation/bloc/bill_sheet_event.dart';
import 'package:hisaab/settings/presentation/bloc/bill_sheet_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_budget_settings_repository.dart';
import '../../../helpers/fakes/fake_category_repository.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_recurring_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

final RecurringRule _card = RecurringRule(
  id: 9,
  label: 'Credit card',
  amount: Money.fromMajor(8000),
  kind: EntryKind.spent,
  categoryId: 12,
  schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 10, 26)),
  nextDue: const CalendarDate(2026, 11, 26),
  amountMode: AmountMode.card,
);

Entry _paid(int id, CalendarDate date, {bool full = true}) => Entry(
      id: id,
      amount: Money.fromMajor(8000),
      kind: EntryKind.cardPaid,
      categoryId: 12,
      date: date,
      createdAt: DateTime(date.year, date.month, date.day, 9),
      recurringId: 9,
      card: Option<CardAnswers>.of(CardAnswers(paidInFull: full, onTime: true)),
    );

void main() {
  late FakeRecurringRepository recurring;
  late FakeLedgerRepository ledger;
  late FakeHaptics haptics;

  setUp(() {
    ledger = FakeLedgerRepository(<Entry>[_paid(1, const CalendarDate(2026, 9, 26)), _paid(2, WorkedExample.today, full: false)]);
    haptics = FakeHaptics();
  });

  tearDown(() async {
    await recurring.dispose();
    await ledger.dispose();
  });

  Future<BillSheetBloc> open(RecurringRule rule, {bool withCheck = true}) async {
    recurring = FakeRecurringRepository(<RecurringRule>[rule]);
    final FakeClock clock = FakeClock(WorkedExample.now);
    final BillSheetBloc bloc = BillSheetBloc(
      rule: rule,
      editBill: EditBill(recurring: recurring, categories: FakeCategoryRepository(), clock: clock),
      getStatus: GetBillStatus(
        ledger: ledger,
        clock: clock,
        summary: GetCycleSummary(
          ledger: ledger,
          recurring: recurring,
          settings: FakeBudgetSettingsRepository(),
          periods: const PeriodCalculator(),
          clock: clock,
        ),
      ),
      haptics: haptics,
      getCardCheck: withCheck ? GetCardCheck(ledger: ledger, clock: clock) : null,
    );
    addTearDown(bloc.close);
    await pumpEventQueue();
    return bloc;
  }

  BillSheetReady ready(BillSheetBloc bloc) => bloc.state as BillSheetReady;

  Future<void> type(BillSheetBloc bloc, String digits) async {
    for (final String key in digits.split('')) {
      await bloc.dispatch(BillSheetKeyPressed(key));
    }
  }

  group('BillSheetBloc: card check (BR-27, FR-SE-1 AC-C1)', () {
    test('a card bill loads its check with the status', () async {
      final BillSheetBloc bloc = await open(_card);
      final CardCheck check = ready(bloc).cardCheck.getOrElse(() => fail('no check'));
      expect(check.count, 2);
      expect(check.paidInFull, 1);
      expect(check.tip, CardTip.part);
    });

    test('a bill that is not a card has no check', () async {
      final BillSheetBloc bloc = await open(_card.copyWith(amountMode: AmountMode.varies));
      expect(ready(bloc).cardCheck, const Option<CardCheck>.none());
    });

    test('without the reader, or when it fails, there is no check', () async {
      expect(ready(await open(_card, withCheck: false)).cardCheck, const Option<CardCheck>.none());
      ledger.failure = DatabaseFailure('disk');
      expect(ready(await open(_card)).cardCheck, const Option<CardCheck>.none());
    });
  });

  group('BillSheetBloc: card limit (FR-SE-1 AC-C3)', () {
    test('opens empty when not set, prefilled when set', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      expect(ready(bloc).rupees, 0);
      final BillSheetBloc limited = await open(_card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))));
      await limited.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      expect(ready(limited).rupees, 100000);
      expect(ready(limited).fresh, isTrue);
    });

    test('Save stores the limit, flashes the row and keeps the rest of the bill', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      await type(bloc, '100000');
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).rule.cardLimit, Option<Money>.of(Money.fromMajor(100000)));
      expect(ready(bloc).rule.amountMode, AmountMode.card);
      expect(ready(bloc).justSaved, const Option<BillAnswer>.of(BillAnswer.cardLimit));
      expect(ready(bloc).open, const Option<BillAnswer>.none());
      expect(recurring.rules.single.cardLimit, Option<Money>.of(Money.fromMajor(100000)));
    });

    test('Save at ₹0 does nothing; an unchanged limit writes nothing', () async {
      final BillSheetBloc bloc = await open(_card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))));
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      await bloc.dispatch(const BillSheetCleared());
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).open, const Option<BillAnswer>.of(BillAnswer.cardLimit));
      await type(bloc, '100000');
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).open, const Option<BillAnswer>.none());
      expect(ready(bloc).changed, isFalse);
    });

    test('Clear removes the limit at once; with none set it does nothing', () async {
      final BillSheetBloc bloc = await open(_card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))));
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      await bloc.dispatch(const BillSheetCardValueCleared());
      expect(ready(bloc).rule.cardLimit, const Option<Money>.none());
      expect(ready(bloc).justSaved, const Option<BillAnswer>.of(BillAnswer.cardLimit));
      final BillSheetBloc plain = await open(_card);
      await plain.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      await plain.dispatch(const BillSheetCardValueCleared());
      expect(ready(plain).changed, isFalse);
    });

    test('a failed save keeps the question with "Couldn\'t save"', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardLimit));
      await type(bloc, '5');
      recurring.failure = DatabaseFailure('disk');
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).saveFailed, isTrue);
      expect(ready(bloc).open, const Option<BillAnswer>.of(BillAnswer.cardLimit));
    });
  });

  group('BillSheetBloc: interest (FR-SE-1 AC-C4, D252)', () {
    test('digits fill from the right in hundredths, and Save stores the rate', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      await type(bloc, '375');
      expect(ready(bloc).rupees, 375);
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).rule.cardInterest, CardInterest.of(375));
    });

    test('a 4th digit is refused with the reject haptic (E207)', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      await type(bloc, '375');
      await bloc.dispatch(const BillSheetKeyPressed('1'));
      expect(ready(bloc).rupees, 375);
      expect(ready(bloc).rejections, 1);
      expect(haptics.events.last, 'reject');
    });

    test('00 adds two zeros, and is refused past three digits', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      await type(bloc, '3');
      await bloc.dispatch(const BillSheetKeyPressed('00'));
      expect(ready(bloc).rupees, 300);
      await bloc.dispatch(const BillSheetKeyPressed('00'));
      expect(ready(bloc).rupees, 300);
      expect(ready(bloc).rejections, 1);
    });

    test('opens prefilled with the rate; the first key replaces it; ⌫ drops the last digit', () async {
      final BillSheetBloc bloc = await open(_card.copyWith(cardInterest: CardInterest.of(350)));
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      expect(ready(bloc).rupees, 350);
      await type(bloc, '4');
      expect(ready(bloc).rupees, 4);
      await bloc.dispatch(const BillSheetBackspacePressed());
      expect(ready(bloc).rupees, 0);
    });

    test('Save at 0 does nothing; Clear removes the rate', () async {
      final BillSheetBloc bloc = await open(_card.copyWith(cardInterest: CardInterest.of(350)));
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      await bloc.dispatch(const BillSheetCleared());
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(ready(bloc).open, const Option<BillAnswer>.of(BillAnswer.cardInterest));
      await bloc.dispatch(const BillSheetCardValueCleared());
      expect(ready(bloc).rule.cardInterest, const Option<CardInterest>.none());
    });

    test('a second Save while the first is in flight writes once (droppable)', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.cardInterest));
      await type(bloc, '375');
      final Completer<void> gate = Completer<void>();
      recurring.nextUpdateGate = gate;
      bloc.add(const BillSheetCardValueSaved());
      await pumpEventQueue();
      bloc.add(const BillSheetCardValueSaved());
      await pumpEventQueue();
      gate.complete();
      await pumpEventQueue();
      expect(recurring.updates, hasLength(1));
    });

    test('Save and Clear do nothing on another question', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetAnswerOpened(BillAnswer.day));
      await bloc.dispatch(const BillSheetCardValueSaved());
      await bloc.dispatch(const BillSheetCardValueCleared());
      expect(ready(bloc).open, const Option<BillAnswer>.of(BillAnswer.day));
      expect(ready(bloc).changed, isFalse);
    });
  
    test('Save after the sheet has closed does nothing', () async {
      final BillSheetBloc bloc = await open(_card);
      await bloc.dispatch(const BillSheetBackPressed());
      await bloc.dispatch(const BillSheetCardValueSaved());
      expect(bloc.state, isA<BillSheetClosed>());
      expect(recurring.updates, isEmpty);
    });
});
}
