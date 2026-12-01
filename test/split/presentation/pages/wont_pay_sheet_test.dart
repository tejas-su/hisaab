import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/split/presentation/pages/wont_pay_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pump_app.dart';

const ValueKey<String> _count = ValueKey<String>('wont-pay-count');
const ValueKey<String> _wait = ValueKey<String>('wont-pay-wait');

Future<void> _openWontPay(WidgetTester tester) async {
  await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
  await ComingBackHarness.tap(tester, find.byKey(const ValueKey<String>('person-wont-pay')));
}

/// Presses the system Back: the top route closes, if one is open.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  late ComingBackHarness harness;

  setUp(() => harness = ComingBackHarness());

  group('WontPaySheet (FR-PO-6)', () {
    testWidgets('asks "Rahul won\'t pay?" and says the ₹1,500 becomes your own spending', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openWontPay(tester);
      expect(find.text("Rahul won't pay?"), findsOneWidget);
      expect(find.text('The ₹1,500 becomes your own spending.'), findsOneWidget);
      expect(find.text('Count it as mine'), findsOneWidget);
      expect(find.text('Keep waiting'), findsOneWidget);
    });

    testWidgets('Count it as mine writes it off, closes, and offers "₹1,500 counted as yours" with Undo', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openWontPay(tester);
      await ComingBackHarness.tap(tester, find.byKey(_count));
      expect(find.byType(WontPaySheet), findsNothing);
      expect(harness.shares.setShareAmountsCalls, hasLength(1));
      expect(find.text('₹1,500 counted as yours'), findsOneWidget);
      expect(find.text('₹1,800'), findsOneWidget);
      await ComingBackHarness.tap(tester, find.text('Undo'));
      expect(harness.shares.setShareAmountsCalls, hasLength(2));
      expect(find.text('₹3,300'), findsOneWidget);
    });

    testWidgets('Keep waiting closes with nothing written', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openWontPay(tester);
      await ComingBackHarness.tap(tester, find.byKey(_wait));
      expect(find.byType(WontPaySheet), findsNothing);
      expect(harness.shares.setShareAmountsCalls, isEmpty);
      expect(find.text('₹3,300'), findsOneWidget);
    });

    testWidgets('a failed write keeps the sheet open and says "Couldn\'t save. Try again."', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openWontPay(tester);
      harness.shares.failure = DatabaseFailure('write failed');
      await ComingBackHarness.tap(tester, find.byKey(_count));
      expect(find.byType(WontPaySheet), findsOneWidget);
      expect(find.descendant(of: find.byType(WontPaySheet), matching: find.text("Couldn't save. Try again.")), findsOneWidget);
    });

    testWidgets('a failed write then Keep waiting: the sheet opened again has no "Couldn\'t save" (T12)', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openWontPay(tester);
      harness.shares.failure = DatabaseFailure('write failed');
      await ComingBackHarness.tap(tester, find.byKey(_count));
      harness.shares.failure = null;
      await ComingBackHarness.tap(tester, find.byKey(_wait));
      await _systemBack(tester);
      await _openWontPay(tester);
      expect(find.byType(WontPaySheet), findsOneWidget);
      expect(find.text("Couldn't save. Try again."), findsNothing);
    });

    testWidgets('reads the amount in words', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      await _openWontPay(tester);
      expect(find.bySemanticsLabel('The 1,500 rupees becomes your own spending.'), findsOneWidget);
      handle.dispose();
    });

    for (final ({String name, Size size}) window in <({String name, Size size})>[
      (name: '320x568', size: TestWindows.smallPhone),
      (name: '412x400 split-screen', size: TestWindows.splitScreen),
      (name: 'tablet', size: TestWindows.tablet),
    ]) {
      testWidgets('at ${window.name} with 2x text both keys stay reachable and at least 48dp', (WidgetTester tester) async {
        await harness.pump(tester, size: window.size, textScale: 2);
        await _openWontPay(tester);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(_wait));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byKey(_count)).height >= 48, isTrue);
        expect(tester.getSize(find.byKey(_wait)).height >= 48, isTrue);
      });
    }
  });
}
