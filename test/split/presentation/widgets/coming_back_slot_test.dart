import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/split.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ComingBackHarness harness;

  setUp(() => harness = ComingBackHarness());

  Future<void> pumpIn(WidgetTester tester, Widget child) async {
    final ComingBackBloc bloc = await harness.loaded(tester);
    await pumpApp(
      tester,
      BlocProvider<ComingBackBloc>.value(
        value: bloc,
        child: Scaffold(body: child),
      ),
    );
    await tester.settle();
  }

  group('ComingBackSlot (FR-PO-4)', () {
    testWidgets('with ₹3,300 owed by three it reads "₹3,300 to come back from 3 people" and opens', (
      WidgetTester tester,
    ) async {
      int opened = 0;
      await pumpIn(tester, ComingBackSlot(onOpen: () => opened++));
      expect(find.text('₹3,300 to come back from 3 people'), findsOneWidget);
      await tester.tap(find.byType(ComingBackRow));
      expect(opened, 1);
    });

    testWidgets('with one person owing it names them', (WidgetTester tester) async {
      harness.shares.records.removeWhere((ShareRecord r) => r.personId != ComingBackPeople.rahul.id);
      await pumpIn(tester, ComingBackSlot(onOpen: () {}));
      expect(find.text('₹1,500 to come back from Rahul'), findsOneWidget);
    });

    testWidgets('with nobody owing it collapses to nothing', (WidgetTester tester) async {
      harness.shares.records.clear();
      await pumpIn(tester, ComingBackSlot(onOpen: () {}));
      expect(find.byType(ComingBackRow), findsNothing);
      expect(tester.getSize(find.byType(ComingBackSlot)).height, 0);
    });

    testWidgets('a screen reader reads the amount in words as one button', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpIn(tester, ComingBackSlot(onOpen: () {}));
      expect(find.bySemanticsLabel('3,300 rupees to come back from 3 people'), findsOneWidget);
      handle.dispose();
    });
  });

  group('PaidForOthersSettingsRow (FR-PO-5)', () {
    testWidgets('says "₹3,300 to come back" and opens', (WidgetTester tester) async {
      int opened = 0;
      await pumpIn(tester, PaidForOthersSettingsRow(onOpen: () => opened++));
      expect(find.text('Paid for others'), findsOneWidget);
      expect(find.text('₹3,300 to come back'), findsOneWidget);
      await tester.tap(find.text('Paid for others'));
      expect(opened, 1);
    });

    testWidgets('says "Nothing to come back" when nobody owes', (WidgetTester tester) async {
      harness.shares.records.clear();
      await pumpIn(tester, PaidForOthersSettingsRow(onOpen: () {}));
      expect(find.text('Nothing to come back'), findsOneWidget);
    });
  });
}
