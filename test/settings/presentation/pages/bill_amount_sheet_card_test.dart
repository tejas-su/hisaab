import 'package:hisaab/core/errors/failure.dart';

import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/settings/presentation/bloc/bill_amount_bloc.dart';
import 'package:hisaab/settings/presentation/bloc/bill_amount_event.dart';
import 'package:hisaab/settings/presentation/pages/bill_amount_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_recurring_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';
import '../../../helpers/pump_app.dart';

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

  setUp(() => ledger = FakeLedgerRepository());

  tearDown(() => ledger.dispose());

  /// Opens a card bill due on [due] (today is Mon 26 Oct) and returns what the sheet reports when it closes.
  Future<Future<Option<BillAmountOutcome>>> open(WidgetTester tester, CalendarDate due) async {
    recurring = FakeRecurringRepository(<RecurringRule>[_card(due)]);
    final FakeClock clock = FakeClock(WorkedExample.now);
    final BillAmountBloc bloc = await tester.buildBloc(
      () => BillAmountBloc(
        occurrence: Occurrence(rule: _card(due), date: due),
        getLastAmount: GetLastBillAmount(ledger: ledger, clock: clock),
        enter: EnterBillAmount(ledger: ledger, recurring: recurring),
        skip: SkipBillOccurrence(recurring: recurring),
        haptics: FakeHaptics(),
        clock: clock,
      )..add(const BillAmountLoadRequested()),
    );
    await pumpApp(tester, const Scaffold());
    final Future<Option<BillAmountOutcome>> outcome = BillAmountSheet.show(tester.element(find.byType(Scaffold)), bloc);
    await tester.settle();
    return outcome;
  }

  group('BillAmountSheet, card bill (FR-HO-8 AC-9, AC-10)', () {
    testWidgets('two keys in place of Save', (WidgetTester tester) async {
      await open(tester, WorkedExample.today);
      expect(find.byKey(const ValueKey<String>('bill-paid-all')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('bill-paid-part')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('bill-amount-save')), findsNothing);
      expect(find.text('Paid it all'), findsOneWidget);
      expect(find.text('Paid part of it'), findsOneWidget);
    });

    testWidgets('Paid it all on the due day closes with the entry, paid in full (E200)', (WidgetTester tester) async {
      final Future<Option<BillAmountOutcome>> outcome = await open(tester, WorkedExample.today);
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-all')));
      await tester.settle();
      expect(find.byType(BillAmountSheet), findsNothing);
      expect((await outcome).isSome(), isTrue);
      expect(ledger.entries.single.card, const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: true)));
    });

    testWidgets('late: Paid part of it asks "Paid by", and No, after saves it late (E201)', (WidgetTester tester) async {
      await open(tester, const CalendarDate(2026, 10, 24));
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-part')));
      await tester.settle();
      expect(find.text('Paid by 24 Oct?'), findsOneWidget);
      expect(find.text('It was due 2 days ago. Your bank counts the day it got the money.'), findsOneWidget);
      expect(find.text('Paid part of it'), findsOneWidget);
      expect(ledger.entries, isEmpty);
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-late')));
      await tester.settle();
      expect(find.byType(BillAmountSheet), findsNothing);
      expect(ledger.entries.single.card, const Option<CardAnswers>.of(CardAnswers(paidInFull: false, onTime: false)));
    });

    testWidgets('a day late says "yesterday"; Yes, by saves it on time', (WidgetTester tester) async {
      await open(tester, const CalendarDate(2026, 10, 25));
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-all')));
      await tester.settle();
      expect(find.text('It was due yesterday. Your bank counts the day it got the money.'), findsOneWidget);
      expect(find.text('Paid it all'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-on-time')));
      await tester.settle();
      expect(ledger.entries.single.card, const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: true)));
    });

    testWidgets('Back on "Paid by" returns to the keypad and keeps the sheet open (E202)', (WidgetTester tester) async {
      await open(tester, const CalendarDate(2026, 10, 24));
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-all')));
      await tester.settle();
      await tester.tap(find.byKey(const ValueKey<String>('back-well')));
      await tester.settle();
      expect(find.byType(BillAmountSheet), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('bill-paid-all')), findsOneWidget);
      expect(ledger.entries, isEmpty);
    });

    testWidgets('a failed save on "Paid by" says so and stays', (WidgetTester tester) async {
      await open(tester, const CalendarDate(2026, 10, 24));
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-all')));
      await tester.settle();
      ledger.failure = DatabaseFailure('disk');
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-on-time')));
      await tester.settle();
      expect(find.text("Couldn't save. Try again."), findsOneWidget);
      expect(find.text('Paid by 24 Oct?'), findsOneWidget);
    });

    testWidgets('at ₹0 Paid part of it does nothing', (WidgetTester tester) async {
      await open(tester, WorkedExample.today);
      await tester.longPress(find.bySemanticsLabel('Delete last digit. Touch and hold to clear all'));
      await tester.settle();
      await tester.tap(find.byKey(const ValueKey<String>('bill-paid-part')));
      await tester.settle();
      expect(find.byType(BillAmountSheet), findsOneWidget);
      expect(ledger.entries, isEmpty);
    });
  });
}
