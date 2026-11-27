import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pump_app.dart';

Finder _row(Person person) => find.byKey(ValueKey<String>('coming-back-${person.id}'));

void main() {
  late ComingBackHarness harness;

  setUp(() => harness = ComingBackHarness());

  group('ComingBackPage (FR-PO-5)', () {
    testWidgets('shows the total and lists Rahul, Amit and Priya largest first', (WidgetTester tester) async {
      await harness.pump(tester);
      expect(find.text('Coming back'), findsOneWidget);
      expect(find.text('To come back to you'), findsOneWidget);
      expect(find.text('₹3,300'), findsOneWidget);
      expect(find.text('from 3 people · not counted as your spending'), findsOneWidget);
      final double rahul = tester.getTopLeft(_row(ComingBackPeople.rahul)).dy;
      final double amit = tester.getTopLeft(_row(ComingBackPeople.amit)).dy;
      final double priya = tester.getTopLeft(_row(ComingBackPeople.priya)).dy;
      expect(rahul < amit && amit < priya, isTrue);
      expect(find.text('Movie, Cab, Dinner · since 18 Oct'), findsOneWidget);
      expect(find.text('Groceries, Dinner · since 20 Oct'), findsOneWidget);
      expect(find.text('Dinner · since 26 Oct'), findsOneWidget);
      expect(find.text('Tap a name when they pay you back.'), findsOneWidget);
    });

    testWidgets('a row reads its name, amount and entries as one node', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      expect(
        find.bySemanticsLabel('Rahul, 1,500 rupees, Movie, Cab, Dinner · since 18 Oct'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('a share with no note is named by its category, and paid-back shares drop out', (WidgetTester tester) async {
      harness.shares.records.add(ShareRecord(
        entryId: 106,
        personId: ComingBackPeople.priya.id,
        amount: Money.fromMajor(200),
        date: const CalendarDate(2026, 10, 28),
        categoryId: SeedCategoryIds.travel,
      ));
      harness.shares.paybackRows.add(Payback(id: 1, personId: ComingBackPeople.rahul.id, amount: Money.fromMajor(900), date: const CalendarDate(2026, 10, 30)));
      await harness.pump(tester);
      expect(find.text('Dinner, Travel · since 26 Oct'), findsOneWidget);
      expect(find.text('Dinner · since 26 Oct'), findsOneWidget);
    });

    testWidgets('with nobody owing it reads "Nobody owes you anything right now."', (WidgetTester tester) async {
      harness.shares.records.clear();
      await harness.pump(tester);
      expect(find.text('Nobody owes you anything right now.'), findsOneWidget);
      expect(find.text('To come back to you'), findsNothing);
    });

    testWidgets('a failed read offers Try again, which reloads', (WidgetTester tester) async {
      harness.shares.failure = DatabaseFailure('read failed');
      await harness.pump(tester);
      expect(find.text("Couldn't open this."), findsOneWidget);
      harness.shares.failure = null;
      await ComingBackHarness.tap(tester, find.byKey(const ValueKey<String>('coming-back-retry')));
      expect(find.text('₹3,300'), findsOneWidget);
    });

    for (final ({String name, Size size}) window in <({String name, Size size})>[
      (name: 'phone', size: TestWindows.phone),
      (name: '320x568', size: TestWindows.smallPhone),
      (name: 'phone landscape', size: TestWindows.phoneLandscape),
      (name: '412x400 split-screen', size: TestWindows.splitScreen),
      (name: 'foldable unfolded', size: TestWindows.foldableUnfolded),
      (name: 'tablet', size: TestWindows.tablet),
    ]) {
      for (final double scale in <double>[1, 2]) {
        testWidgets('lays out at ${window.name} with ${scale}x text, rows inside one column', (WidgetTester tester) async {
          await harness.pump(tester, size: window.size, textScale: scale);
          expect(tester.takeException(), isNull);
          final Rect rahul = tester.getRect(_row(ComingBackPeople.rahul));
          expect(rahul.width <= 560 - 2 * 20 + 0.5, isTrue);
          expect(rahul.height >= 48, isTrue);
          expect(rahul.left >= 0 && rahul.right <= window.size.width, isTrue);
        });
      }
    }

    testWidgets('rows meet the tap-target and labelling guidelines', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
