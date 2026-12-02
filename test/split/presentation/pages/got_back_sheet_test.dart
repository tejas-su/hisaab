import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/split/presentation/pages/got_back_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pinned_keypad_expectations.dart';
import '../../../helpers/pump_app.dart';

const ValueKey<String> _all = ValueKey<String>('got-back-all');
const ValueKey<String> _save = ValueKey<String>('got-back-save');
const ValueKey<String> _slot = ValueKey<String>('got-back-slot');

Finder _inSheet(String text) => find.descendant(of: find.byType(GotBackSheet), matching: find.text(text));

String _slotText(WidgetTester tester) => tester.widget<Text>(find.byKey(_slot)).data ?? '';

/// Presses the system Back: the top route closes, if one is open.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  late ComingBackHarness harness;

  setUp(() => harness = ComingBackHarness());

  group('GotBackSheet (FR-PO-6)', () {
    testWidgets('asks how much Rahul gave, prefilled with all ₹1,500 and "All back"', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      expect(find.text('How much did Rahul give?'), findsOneWidget);
      expect(_inSheet('₹1,500'), findsOneWidget);
      expect(_slotText(tester), 'All back');
    });

    testWidgets('Save straight away records all ₹1,500 in one tap', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.byType(GotBackSheet), findsNothing);
      expect(harness.shares.paybackRows.single.amount, Money.fromMajor(1500));
      expect(find.text('Got ₹1,500 from Rahul'), findsOneWidget);
    });

    testWidgets('typing 1,000 leaves "₹500 still to come back"', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['1', '00', '0']);
      expect(_inSheet('₹1,000'), findsOneWidget);
      expect(_slotText(tester), '₹500 still to come back');
    });

    testWidgets('All of it fills the ₹1,500 owed and reads "All back"', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['5']);
      await ComingBackHarness.tap(tester, find.byKey(_all));
      expect(_inSheet('₹1,500'), findsOneWidget);
      expect(_slotText(tester), 'All back');
    });

    testWidgets('a digit past what is owed is refused with the reject haptic; nothing changes (E175)', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['2', '00', '0']);
      expect(_inSheet('₹200'), findsOneWidget);
      expect(harness.haptics.events.last, 'reject');
      expect(_slotText(tester), '₹1,300 still to come back');
    });

    testWidgets('⌫ drops the last digit and holding it clears', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['1', '2']);
      await ComingBackHarness.tap(tester, find.bySemanticsLabel(RegExp('^Delete last digit')));
      expect(_inSheet('₹1'), findsOneWidget);
      await tester.longPress(find.bySemanticsLabel(RegExp('^Delete last digit')));
      await tester.settle();
      expect(_inSheet('₹0'), findsOneWidget);
    });

    testWidgets('Save is off at ₹0', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.tap(tester, find.byKey(_all));
      expect(_inSheet('₹0'), findsOneWidget);
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(harness.shares.paybackRows, isEmpty);
      expect(find.byType(GotBackSheet), findsOneWidget);
    });

    testWidgets('Save records it, closes, and the page offers "Got ₹1,000 from Rahul" with Undo', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['1', '00', '0']);
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.byType(GotBackSheet), findsNothing);
      expect(harness.shares.paybackRows.single.amount, Money.fromMajor(1000));
      expect(harness.shares.paybackRows.single.date, const CalendarDate(2026, 10, 31));
      expect(find.text('Got ₹1,000 from Rahul'), findsOneWidget);
      expect(find.text('₹2,300'), findsOneWidget);
      await ComingBackHarness.tap(tester, find.text('Undo'));
      expect(harness.shares.paybackRows, isEmpty);
      expect(find.text('₹3,300'), findsOneWidget);
    });

    testWidgets('a failed save keeps the sheet open and says "Couldn\'t save. Try again."', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['5']);
      harness.shares.failure = DatabaseFailure('write failed');
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.byType(GotBackSheet), findsOneWidget);
      expect(_inSheet("Couldn't save. Try again."), findsOneWidget);
    });

    testWidgets('after a failed save, the sheet opened again has no "Couldn\'t save" (T12)', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      await ComingBackHarness.type(tester, <String>['5']);
      harness.shares.failure = DatabaseFailure('write failed');
      await ComingBackHarness.tap(tester, find.byKey(_save));
      harness.shares.failure = null;
      await _systemBack(tester);
      await _systemBack(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      expect(find.byType(GotBackSheet), findsOneWidget);
      expect(find.text("Couldn't save. Try again."), findsNothing);
    });

    for (final PinnedCase window in <PinnedCase>[
      ...pinnedCases,
      (name: 'phone at 2x text', size: TestWindows.phone, textScale: 2, bottomInset: 0, features: const <DisplayFeature>[]),
    ]) {
      testWidgets('keeps the amount, keypad and Save on screen: ${window.name}', (WidgetTester tester) async {
        setBottomInset(tester, window.bottomInset);
        await harness.pump(tester, size: window.size, textScale: window.textScale, features: window.features);
        await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
        expect(tester.takeException(), isNull);
        expectPinnedOnScreen(tester, window: window, amount: _inSheet('₹1,500'), action: find.byKey(_save));
      });
    }
  });
}
