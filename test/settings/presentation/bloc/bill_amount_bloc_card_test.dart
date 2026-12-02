import 'dart:async';

import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/settings/presentation/bloc/bill_amount_bloc.dart';
import 'package:hisaab/settings/presentation/bloc/bill_amount_event.dart';
import 'package:hisaab/settings/presentation/bloc/bill_amount_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_recurring_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

RecurringRule _card(CalendarDate due) => RecurringRule(
      id: 9,
      label: 'Credit card',
      amount: Money.fromMajor(8000),
      kind: EntryKind.spent,
      categoryId: 12,
      schedule: Schedule(frequency: Frequency.monthly, anchor: due),
      nextDue: due,
      amountMode: AmountMode.card,
    );

void main() {
  late FakeLedgerRepository ledger;
  late FakeRecurringRepository recurring;
  late FakeHaptics haptics;

  setUp(() {
    ledger = FakeLedgerRepository();
    haptics = FakeHaptics();
  });

  tearDown(() => ledger.dispose());

  /// A card bill due on [due], with today the worked example's Mon 26 Oct.
  Future<BillAmountBloc> open(CalendarDate due, {bool withClock = true}) async {
    recurring = FakeRecurringRepository(<RecurringRule>[_card(due)]);
    final FakeClock clock = FakeClock(WorkedExample.now);
    final BillAmountBloc bloc = BillAmountBloc(
      occurrence: Occurrence(rule: _card(due), date: due),
      getLastAmount: GetLastBillAmount(ledger: ledger, clock: clock),
      enter: EnterBillAmount(ledger: ledger, recurring: recurring),
      skip: SkipBillOccurrence(recurring: recurring),
      haptics: haptics,
      clock: withClock ? clock : null,
    );
    addTearDown(bloc.close);
    await bloc.dispatch(const BillAmountLoadRequested());
    return bloc;
  }

  Option<CardAnswers> savedAnswers() => ledger.entries.single.card;

  group('BillAmountBloc, card bill (BR-27, FR-HO-8 AC-9 to AC-11)', () {
    test('Paid it all on the due day saves at once as paid in full, on time (E200)', () async {
      final BillAmountBloc bloc = await open(WorkedExample.today);
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      expect(bloc.state, isA<BillAmountDone>());
      expect(savedAnswers(), const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: true)));
      expect(ledger.entries.single.kind, EntryKind.cardPaid);
    });

    test('Paid part of it before the due day saves as part, on time', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 28));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: false));
      expect(savedAnswers(), const Option<CardAnswers>.of(CardAnswers(paidInFull: false, onTime: true)));
    });

    test('after the due day it asks first, saving nothing yet (E201)', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: false));
      final BillAmountEditing asking = bloc.state as BillAmountEditing;
      expect(asking.askingOnTime, const Option<bool>.of(false));
      expect(asking.daysLate, 2);
      expect(ledger.entries, isEmpty);
    });

    test('No, after saves it as late with the chosen key', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: false));
      await bloc.dispatch(const BillAmountOnTimeAnswered(onTime: false));
      expect(bloc.state, isA<BillAmountDone>());
      expect(savedAnswers(), const Option<CardAnswers>.of(CardAnswers(paidInFull: false, onTime: false)));
    });

    test('Yes, by saves it as on time', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      await bloc.dispatch(const BillAmountOnTimeAnswered(onTime: true));
      expect(savedAnswers(), const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: true)));
    });

    test('Back from the question returns to the keypad with the amount kept (E202)', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountKeyPressed('5'));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      await bloc.dispatch(const BillAmountOnTimeBackPressed());
      final BillAmountEditing back = bloc.state as BillAmountEditing;
      expect(back.askingOnTime, const Option<bool>.none());
      expect(back.rupees, 5);
      expect(ledger.entries, isEmpty);
    });

    test('keys do nothing while the question shows', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      await bloc.dispatch(const BillAmountKeyPressed('5'));
      expect((bloc.state as BillAmountEditing).rupees, 8000);
    });

    test('an answer with no question showing does nothing', () async {
      final BillAmountBloc bloc = await open(WorkedExample.today);
      await bloc.dispatch(const BillAmountOnTimeAnswered(onTime: true));
      await bloc.dispatch(const BillAmountOnTimeBackPressed());
      expect(bloc.state, isA<BillAmountEditing>());
      expect(ledger.entries, isEmpty);
    });

    test('at ₹0 neither key does anything', () async {
      final BillAmountBloc bloc = await open(WorkedExample.today);
      await bloc.dispatch(const BillAmountCleared());
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      expect(bloc.state, isA<BillAmountEditing>());
      expect(ledger.entries, isEmpty);
    });

    test('without a clock it never asks', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24), withClock: false);
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      expect(savedAnswers(), const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: true)));
    });

    test('a second key while the first is in flight writes once (droppable)', () async {
      final BillAmountBloc bloc = await open(WorkedExample.today);
      final Completer<void> gate = Completer<void>();
      recurring.nextUpdateGate = gate;
      bloc.add(const BillAmountPaidPressed(paidInFull: true));
      await pumpEventQueue();
      bloc.add(const BillAmountPaidPressed(paidInFull: false));
      await pumpEventQueue();
      gate.complete();
      await pumpEventQueue();
      expect(ledger.entries, hasLength(1));
    });

    test('a second answer while the first is in flight writes once (droppable)', () async {
      final BillAmountBloc bloc = await open(const CalendarDate(2026, 10, 24));
      await bloc.dispatch(const BillAmountPaidPressed(paidInFull: true));
      final Completer<void> gate = Completer<void>();
      recurring.nextUpdateGate = gate;
      bloc.add(const BillAmountOnTimeAnswered(onTime: true));
      await pumpEventQueue();
      bloc.add(const BillAmountOnTimeAnswered(onTime: false));
      await pumpEventQueue();
      gate.complete();
      await pumpEventQueue();
      expect(ledger.entries, hasLength(1));
    });

    test('events compare by their fields', () {
      expect(const BillAmountPaidPressed(paidInFull: true).props, <Object?>[true]);
      expect(const BillAmountOnTimeAnswered(onTime: false).props, <Object?>[false]);
      expect(const BillAmountOnTimeBackPressed(), const BillAmountOnTimeBackPressed());
    });
  });
}
