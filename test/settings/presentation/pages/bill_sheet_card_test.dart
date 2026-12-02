import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/settings/presentation/bloc/bill_sheet_bloc.dart';
import 'package:hisaab/settings/presentation/bloc/bill_sheet_state.dart';
import 'package:hisaab/settings/presentation/pages/bill_sheet.dart';
import 'package:material_ui/material_ui.dart';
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
import '../../../helpers/pump_app.dart';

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

Entry _paid(int id, int month, {bool full = true, bool onTime = true}) => Entry(
      id: id,
      amount: Money.fromMajor(8000),
      kind: EntryKind.cardPaid,
      categoryId: 12,
      date: CalendarDate(2026, month, 26),
      createdAt: DateTime(2026, month, 26, 9),
      recurringId: 9,
      card: Option<CardAnswers>.of(CardAnswers(paidInFull: full, onTime: onTime)),
    );

void main() {
  late FakeRecurringRepository recurring;
  late FakeLedgerRepository ledger;

  tearDown(() async {
    await recurring.dispose();
    await ledger.dispose();
  });

  Future<void> open(WidgetTester tester, RecurringRule rule, List<Entry> entries, {double textScale = 1}) async {
    recurring = FakeRecurringRepository(<RecurringRule>[rule]);
    ledger = FakeLedgerRepository(entries);
    final FakeClock clock = FakeClock(WorkedExample.now);
    final BillSheetBloc bloc = await tester.buildBloc(
      () => BillSheetBloc(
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
        haptics: FakeHaptics(),
        getCardCheck: GetCardCheck(ledger: ledger, clock: clock),
      ),
    );
    await pumpApp(tester, const Scaffold(), size: TestWindows.phone, textScale: textScale);
    final Future<BillSheetOutcome> _ = BillSheet.show(tester.element(find.byType(Scaffold)), bloc);
    await tester.settle();
  }

  final List<Entry> goodRun = <Entry>[_paid(1, 5), _paid(2, 6), _paid(3, 7, full: false), _paid(4, 8), _paid(5, 9), _paid(6, 10)];

  group('BillSheet: card check (FR-SE-1 AC-C1, BR-27)', () {
    testWidgets('a good run: window, counts, limit used and the all-good tip', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))), goodRun);
      expect(find.text('How the card is going'), findsOneWidget);
      expect(find.text('Your last 6 bills'), findsOneWidget);
      expect(find.text('5 of 6'), findsOneWidget);
      expect(find.text('6 of 6'), findsOneWidget);
      expect(find.text('8%'), findsOneWidget);
      expect(find.text('Last bill paid in full: ₹8,000 of ₹1,00,000'), findsOneWidget);
      expect(find.text('Paid it all, on time. That is what helps a credit score most.'), findsOneWidget);
    });

    testWidgets('TalkBack reads the block as one sentence', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))), goodRun);
      expect(
        find.bySemanticsLabel(
          'How the card is going, Your last 6 bills. Paid it all for 5 of 6. Paid on time for 6 of 6. '
          'Limit used 8 percent. Paid it all, on time. That is what helps a credit score most.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('no limit: the line that asks for one, and the late tip', (WidgetTester tester) async {
      await open(tester, _card, <Entry>[_paid(1, 9), _paid(2, 10, full: false, onTime: false)]);
      expect(find.text('Your last 2 bills'), findsOneWidget);
      expect(find.text('Add the card limit to see how much of it you use.'), findsOneWidget);
      expect(find.text('Paying after the due day can add a late fee and lower your credit score.'), findsOneWidget);
    });

    testWidgets('a limit with no bill paid in full, and the part tip with the card\'s rate', (WidgetTester tester) async {
      final RecurringRule card = _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000)), cardInterest: CardInterest.of(375));
      await open(tester, card, <Entry>[_paid(1, 10, full: false)]);
      expect(find.text('Your last bill'), findsOneWidget);
      expect(find.text('Shown after a bill paid in full.'), findsOneWidget);
      expect(find.text("You pay interest on what's left, 3.75% a month on this card. Paying it all avoids it."), findsOneWidget);
    });

    testWidgets('the part tip without a rate says "often over 3%"; over 30% gives the limit tip', (WidgetTester tester) async {
      await open(tester, _card, <Entry>[_paid(1, 10, full: false)]);
      expect(find.text("You pay interest on what's left, often over 3% a month. Paying it all avoids it."), findsOneWidget);
    });

    testWidgets('a bill over 30% of the limit gives the limit tip', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(20000))), <Entry>[_paid(1, 10)]);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('Using under 30% of the limit is better for your credit score.'), findsOneWidget);
    });

    testWidgets('no answered payment: no block (E203)', (WidgetTester tester) async {
      await open(tester, _card, const <Entry>[]);
      expect(find.byKey(const ValueKey<String>('card-check')), findsNothing);
    });
  });

  group('BillSheet: card limit and interest rows (FR-SE-1 AC-C2 to AC-C4)', () {
    testWidgets('a card shows both rows, Not set; another bill shows neither', (WidgetTester tester) async {
      await open(tester, _card, const <Entry>[]);
      expect(find.byKey(const ValueKey<String>('bill-row-cardLimit')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('bill-row-cardInterest')), findsOneWidget);
      expect(find.text('Not set'), findsNWidgets(2));
    });

    testWidgets('a changing bill has no card rows', (WidgetTester tester) async {
      await open(tester, _card.copyWith(amountMode: AmountMode.varies, cardLimit: Option<Money>.of(Money.fromMajor(1))), const <Entry>[]);
      expect(find.byKey(const ValueKey<String>('bill-row-cardLimit')), findsNothing);
    });

    testWidgets('set values read as money and a rate a month', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000)), cardInterest: CardInterest.of(350)), const <Entry>[]);
      expect(find.text('₹1,00,000'), findsOneWidget);
      expect(find.text('3.50% a month'), findsOneWidget);
    });

    testWidgets('the interest question types from the right, and Save stores it', (WidgetTester tester) async {
      await open(tester, _card, const <Entry>[]);
      await tester.tap(find.byKey(const ValueKey<String>('bill-row-cardInterest')));
      await tester.settle();
      expect(find.text('How much interest a month?'), findsOneWidget);
      expect(find.text("It's on your statement, like 3.75% a month. Type 3, 7, 5."), findsOneWidget);
      for (final String key in <String>['3', '7', '5']) {
        await tester.tap(find.byKey(ValueKey<String>('keypad-$key')));
        await tester.settle();
      }
      expect(find.text('3.75%'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('card-value-save')));
      await tester.settle();
      expect(recurring.rules.single.cardInterest, CardInterest.of(375));
      expect(find.text('3.75% a month'), findsOneWidget);
    });

    testWidgets('the limit question shows Clear only when set, and Clear removes it', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardLimit: Option<Money>.of(Money.fromMajor(100000))), const <Entry>[]);
      await tester.tap(find.byKey(const ValueKey<String>('bill-row-cardLimit')));
      await tester.settle();
      expect(find.text("What is the card's limit?"), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('card-value-clear')));
      await tester.settle();
      expect(recurring.rules.single.cardLimit, const Option<Money>.none());
      await tester.tap(find.byKey(const ValueKey<String>('bill-row-cardLimit')));
      await tester.settle();
      expect(find.byKey(const ValueKey<String>('card-value-clear')), findsNothing);
    });

    testWidgets('at large text Clear drops below the rate', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardInterest: CardInterest.of(350)), const <Entry>[], textScale: 1.5);
      await tester.tap(find.byKey(const ValueKey<String>('bill-row-cardInterest')));
      await tester.settle();
      final Offset rate = tester.getTopLeft(find.byKey(const ValueKey<String>('card-interest-typed')));
      final Offset clear = tester.getTopLeft(find.byKey(const ValueKey<String>('card-value-clear')));
      expect(clear.dy, greaterThan(rate.dy));
      expect(tester.takeException(), isNull);
    });
  
    testWidgets('⌫ drops the last digit and a long press clears the rate', (WidgetTester tester) async {
      await open(tester, _card.copyWith(cardInterest: CardInterest.of(375)), const <Entry>[]);
      await tester.tap(find.byKey(const ValueKey<String>('bill-row-cardInterest')));
      await tester.settle();
      await tester.tap(find.bySemanticsLabel('Delete last digit. Touch and hold to clear all'));
      await tester.settle();
      expect(find.text('0.37%'), findsOneWidget);
      await tester.longPress(find.bySemanticsLabel('Delete last digit. Touch and hold to clear all'));
      await tester.settle();
      expect(find.text('0.00%'), findsOneWidget);
    });
});
}
