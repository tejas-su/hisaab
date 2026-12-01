import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/design/app_icon.dart';
import 'package:hisaab/core/design/app_icons.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/widgets/signal_key.dart';
import 'package:hisaab/split/presentation/pages/person_sheet.dart';
import 'package:hisaab/split/presentation/pages/rename_person_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/coming_back_harness.dart';
import '../../../helpers/fixtures/split/coming_back_people.dart';
import '../../../helpers/pump_app.dart';

const ValueKey<String> _field = ValueKey<String>('rename-person-field');
const ValueKey<String> _save = ValueKey<String>('rename-person-save');

Future<void> _openRename(WidgetTester tester) async {
  await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
  await ComingBackHarness.tap(tester, find.byKey(const ValueKey<String>('person-rename')));
}

void main() {
  late ComingBackHarness harness;

  setUp(() => harness = ComingBackHarness());

  group('RenamePersonSheet (FR-PO-6, D247)', () {
    testWidgets('Rename on the slip opens "What\'s their name?" with the name filled in', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      expect(find.byType(PersonSheet), findsNothing);
      expect(find.text("What's their name?"), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(_field)).controller?.text, 'Rahul');
    });

    testWidgets('Save renames, closes, and the list shows the new name', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      await tester.enterText(find.byKey(_field), 'Rahul S');
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.byType(RenamePersonSheet), findsNothing);
      expect(find.text('Rahul S'), findsOneWidget);
    });

    testWidgets('the keyboard\'s done key saves too', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      await tester.enterText(find.byKey(_field), 'Rahul S');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.settle();
      expect(find.byType(RenamePersonSheet), findsNothing);
      expect(harness.shares.stored.first.name, 'Rahul S');
    });

    testWidgets('E199: a name someone else has says so and keeps the sheet and the text', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      await tester.enterText(find.byKey(_field), 'priya');
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.text('Someone is already called priya.'), findsOneWidget);
      expect(find.byType(RenamePersonSheet), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(_field)).controller?.text, 'priya');
    });

    testWidgets('a failed save says "Couldn\'t save. Try again." and keeps the sheet', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      harness.shares.failure = DatabaseFailure('disk');
      await tester.enterText(find.byKey(_field), 'Rahul S');
      await ComingBackHarness.tap(tester, find.byKey(_save));
      expect(find.descendant(of: find.byType(RenamePersonSheet), matching: find.text("Couldn't save. Try again.")), findsOneWidget);
      expect(find.byType(RenamePersonSheet), findsOneWidget);
    });

    testWidgets('Save is off for a blank name and the field stops at 20 characters', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      await tester.enterText(find.byKey(_field), '   ');
      await tester.pump();
      expect(tester.widget<SignalKey>(find.byKey(_save)).onPressed, isNull);
      await tester.enterText(find.byKey(_field), 'A' * 25);
      expect(tester.widget<TextField>(find.byKey(_field)).controller?.text, 'A' * 20);
    });

    testWidgets('the field and Save sit above the open keyboard', (WidgetTester tester) async {
      await harness.pump(tester);
      await _openRename(tester);
      final double keyboard = tester.view.physicalSize.height * 0.4;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final double keyboardTop = (tester.view.physicalSize.height - keyboard) / tester.view.devicePixelRatio;
      expect(tester.getRect(find.byKey(_field)).bottom, lessThanOrEqualTo(keyboardTop));
      expect(tester.getRect(find.byKey(_save)).bottom, lessThanOrEqualTo(keyboardTop));
    });
  });

  group('RenamePersonSheet with TalkBack', () {
    testWidgets('meets tap-target and label guidelines', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      await _openRename(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('fits at 2× text on a small phone with the keyboard open', (WidgetTester tester) async {
      await harness.pump(tester, size: TestWindows.smallPhone, textScale: 2);
      await _openRename(tester);
      tester.view.viewInsets = FakeViewPadding(bottom: tester.view.physicalSize.height * 0.4);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(_save));
      expect(find.byKey(_save).hitTestable(), findsOneWidget);
    });

    testWidgets('the slip\'s pencil reads "Rename Rahul" and meets tap-target and label guidelines', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      expect(find.bySemanticsLabel('Rename Rahul'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('RenamePersonButton on the slip', () {
    testWidgets('is a pencil, not text, and a long-press shows "Rename"', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      final Finder button = find.byKey(const ValueKey<String>('person-rename'));
      expect(find.descendant(of: button, matching: find.byWidgetPredicate((Widget w) => w is AppIcon && w.icon == AppIcons.edit)), findsOneWidget);
      expect(find.descendant(of: button, matching: find.byType(Text)), findsNothing);
      await tester.longPress(button);
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOneWidget);
    });

    testWidgets('its well\'s end is flush with the slip\'s end', (WidgetTester tester) async {
      await harness.pump(tester);
      await ComingBackHarness.openSlip(tester, ComingBackPeople.rahul);
      final Finder well = find.descendant(of: find.byKey(const ValueKey<String>('person-rename')), matching: find.byType(Container)).last;
      expect(tester.getRect(well).right, tester.getRect(find.byKey(const ValueKey<String>('person-got-back'))).right);
    });
  });
}
