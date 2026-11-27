import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/pages/got_back_sheet.dart';
import 'package:hisaab/split/presentation/pages/person_sheet.dart';
import 'package:hisaab/split/presentation/pages/wont_pay_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pump_app.dart';

Finder _line(int entryId) => find.byKey(ValueKey<int>(entryId));

TextDecoration? _decoration(WidgetTester tester, int entryId, String text) =>
    tester.widget<Text>(find.descendant(of: _line(entryId), matching: find.text(text))).style?.decoration;

void main() {
  late ComingBackHarness harness;

  setUp(() {
    harness = ComingBackHarness();
    // why: ₹1,000 back clears Movie (600) and Cab (300), and ₹100 of Dinner, oldest first.
    harness.shares.paybackRows.add(
      Payback(id: 1, personId: ComingBackPeople.rahul.id, amount: Money.fromMajor(1000), date: const CalendarDate(2026, 10, 31)),
    );
  });

  group('PersonSheet (FR-PO-6)', () {
    testWidgets('shows the eyebrow, what is owed and each share oldest first', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      expect(find.byType(PersonSheet), findsOneWidget);
      expect(find.text('COMING BACK FROM RAHUL'), findsOneWidget);
      expect(find.descendant(of: find.byType(PersonSheet), matching: find.text('₹500')), findsOneWidget);
      final double movie = tester.getTopLeft(_line(ComingBackPeople.movie)).dy;
      final double cab = tester.getTopLeft(_line(ComingBackPeople.cab)).dy;
      final double dinner = tester.getTopLeft(_line(ComingBackPeople.dinner)).dy;
      expect(movie < cab && cab < dinner, isTrue);
    });

    testWidgets('strikes through paid-back shares and shows "₹500 of ₹600" for the part paid', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      expect(_decoration(tester, ComingBackPeople.movie, 'Movie · 18 Oct'), TextDecoration.lineThrough);
      expect(_decoration(tester, ComingBackPeople.cab, 'Cab · 22 Oct'), TextDecoration.lineThrough);
      expect(_decoration(tester, ComingBackPeople.dinner, 'Dinner · 26 Oct'), TextDecoration.none);
      expect(find.descendant(of: _line(ComingBackPeople.dinner), matching: find.text('₹500 of ₹600')), findsOneWidget);
    });

    testWidgets('says in words which shares are paid back', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      expect(find.bySemanticsLabel('Movie · 18 Oct, 600 rupees, paid back'), findsOneWidget);
      expect(find.bySemanticsLabel('Dinner · 26 Oct, 500 rupees of 600 rupees'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('an untouched share shows its whole amount', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.amit);
      expect(find.descendant(of: _line(ComingBackPeople.groceries), matching: find.text('₹600')), findsOneWidget);
    });

    testWidgets('Got it back closes the slip and opens the keypad', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openGotBack(tester, ComingBackPeople.rahul);
      expect(find.byType(PersonSheet), findsNothing);
      expect(find.byType(GotBackSheet), findsOneWidget);
    });

    testWidgets('Won\'t pay closes the slip and opens the question', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      await ComingBackHarness.tap(tester, find.byKey(const ValueKey<String>('person-wont-pay')));
      expect(find.byType(PersonSheet), findsNothing);
      expect(find.byType(WontPaySheet), findsOneWidget);
    });

    for (final ({String name, Size size}) window in <({String name, Size size})>[
      (name: '320x568', size: TestWindows.smallPhone),
      (name: 'phone landscape', size: TestWindows.phoneLandscape),
      (name: 'tablet', size: TestWindows.tablet),
    ]) {
      testWidgets('at ${window.name} with 2x text the keys scroll into reach', (WidgetTester tester) async {
        await harness.pump(tester, size: window.size, textScale: 2);
        await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
        expect(tester.takeException(), isNull);
        await ComingBackHarness.tap(tester, find.byKey(const ValueKey<String>('person-wont-pay')));
        expect(find.byType(WontPaySheet), findsOneWidget);
      });
    }
  });
}
