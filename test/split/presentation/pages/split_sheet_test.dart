import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/design/hisaab_colors.dart';
import 'package:hisaab/core/design/hisaab_dimensions.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/split.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_shares_repository.dart';
import '../../../helpers/pinned_keypad_expectations.dart';
import '../../../helpers/pump_app.dart';

final Entry _dinner = Entry(
  id: 7,
  amount: Money.fromMajor(2400),
  kind: EntryKind.spent,
  categoryId: 1,
  date: const CalendarDate(2026, 10, 26),
  createdAt: DateTime(2026, 10, 26, 21, 30),
);

const List<String> _names = <String>['Rahul', 'Priya', 'Amit', 'Neha', 'Karan', 'Sana', 'Vikram', 'Meera', 'Arjun'];

List<Person> _people(int count) => List<Person>.generate(
  count,
  (int i) => Person(id: i + 1, name: _names[i], lastUsedAt: DateTime(2026, 10, 25 - i)),
);

const ValueKey<String> _done = ValueKey<String>('split-done');

ValueKey<String> _chip(int id) => ValueKey<String>('split-chip-$id');

ValueKey<String> _row(int id) => ValueKey<String>('split-row-$id');

void main() {
  late FakeSharesRepository shares;
  late Future<void> shown;

  setUp(() => shares = FakeSharesRepository(people: _people(5)));

  /// Opens the sheet over a page; [shown] completes when it is done.
  Future<void> open(
    WidgetTester tester, {
    Size size = TestWindows.phone,
    double textScale = 1,
    List<DisplayFeature> features = const <DisplayFeature>[],
  }) async {
    final SplitBloc bloc = await tester.buildBloc(
      () => SplitBloc(entry: _dinner, shares: shares, splitEntry: SplitEntry(ledger: FakeLedgerRepository(<Entry>[_dinner]), shares: shares), haptics: FakeHaptics()),
    );
    await pumpApp(tester, const Scaffold(), size: size, textScale: textScale, displayFeatures: features);
    shown = SplitSheet.show(tester.element(find.byType(Scaffold)), bloc, category: 'Food');
    await tester.settle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.settle();
  }

  Future<void> pick(WidgetTester tester, List<int> ids) async {
    for (final int id in ids) {
      await tapAndSettle(tester, find.byKey(_chip(id)));
    }
  }

  group('SplitSheet (FR-PO-3)', () {
    testWidgets('opens with the title, the slip and the name chips', (WidgetTester tester) async {
      await open(tester);
      expect(find.text('Who was it for?'), findsOneWidget);
      expect(find.text('FOOD · 26 OCT'), findsOneWidget);
      expect(find.text('₹2,400'), findsNWidgets(2));
      expect(find.text('Your share'), findsOneWidget);
      expect(find.byKey(_chip(1)), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('split-add-name')), findsOneWidget);
      expect(find.textContaining('comes back to you'), findsNothing);
    });

    testWidgets('picking three shows ₹2,400 paid, 600 each and "₹1,800 comes back to you"', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2, 3]);
      expect(find.text('₹2,400'), findsOneWidget);
      expect(find.text('₹600'), findsNWidgets(4));
      expect(find.descendant(of: find.byKey(_row(2)), matching: find.text('Priya')), findsOneWidget);
      expect(find.text('₹1,800 comes back to you'), findsOneWidget);
    });

    testWidgets('tapping Rahul\'s amount swaps the chips for a keypad; You takes the difference', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2, 3]);
      await tapAndSettle(tester, find.byKey(_row(1)));
      expect(find.byKey(_chip(1)), findsNothing);
      expect(find.byKey(const ValueKey<String>('keypad-5')), findsOneWidget);
      expect(find.text('Takes the difference'), findsOneWidget);
      for (final String key in <String>['3', '0', '0']) {
        await tapAndSettle(tester, find.byKey(ValueKey<String>('keypad-$key')));
      }
      expect(find.descendant(of: find.byKey(_row(1)), matching: find.text('₹300')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey<String>('split-row-you')), matching: find.text('₹900')), findsOneWidget);
      expect(find.text('₹1,500 comes back to you'), findsOneWidget);
    });

    testWidgets('tapping the typed share again, or Back, brings the chips back', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1]);
      await tapAndSettle(tester, find.byKey(_row(1)));
      await tapAndSettle(tester, find.byKey(_row(1)));
      expect(find.byKey(_chip(1)), findsOneWidget);
      await tapAndSettle(tester, find.byKey(_row(1)));
      await tester.binding.handlePopRoute();
      await tester.settle();
      expect(find.byKey(_chip(1)), findsOneWidget);
      expect(find.byType(SplitSheet), findsOneWidget);
    });

    testWidgets('Done saves the split, closes and completes show', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2, 3]);
      await tapAndSettle(tester, find.byKey(_done));
      await tester.pumpAndSettle();
      expect(find.byType(SplitSheet), findsNothing);
      await shown;
      expect(shares.setSharesCalls.single.$2, hasLength(3));
    });

    testWidgets('Back while Done is still writing waits for the write before show completes', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1]);
      final Completer<void> slow = Completer<void>();
      shares.setSharesGate = slow;
      await tapAndSettle(tester, find.byKey(_done));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      bool done = false;
      unawaited(shown.then((void _) => done = true));
      await tester.settle();
      expect(done, isFalse);
      slow.complete();
      await tester.settle();
      expect(done, isTrue);
      expect(shares.setSharesCalls, hasLength(1));
    });

    testWidgets('⌫ shortens the typed share and holding it clears it', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2, 3]);
      await tapAndSettle(tester, find.byKey(_row(1)));
      await tapAndSettle(tester, find.bySemanticsLabel(RegExp('^Delete last digit')));
      expect(find.descendant(of: find.byKey(_row(1)), matching: find.text('₹60')), findsOneWidget);
      await tester.longPress(find.bySemanticsLabel(RegExp('^Delete last digit')));
      await tester.settle();
      expect(find.descendant(of: find.byKey(_row(1)), matching: find.text('₹0')), findsOneWidget);
    });

    testWidgets('Back closes it with nothing saved', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await shown;
      expect(find.byType(SplitSheet), findsNothing);
      expect(shares.setSharesCalls, isEmpty);
    });

    testWidgets('E181: a failed save says so and keeps everything', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2]);
      shares.failure = DatabaseFailure('disk');
      await tapAndSettle(tester, find.byKey(_done));
      expect(find.byType(SplitSheet), findsOneWidget);
      expect(find.text("Couldn't save. Try again."), findsOneWidget);
      expect(find.text('₹800'), findsNWidgets(3));
    });

    testWidgets('+ Name opens "Their name"; a new name is picked and the field closes', (WidgetTester tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey<String>('split-add-name')));
      expect(find.text('Their name'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey<String>('split-name-field')), 'Zoya');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.settle();
      expect(find.byKey(const ValueKey<String>('split-name-field')), findsNothing);
      expect(find.descendant(of: find.byKey(_row(6)), matching: find.text('Zoya')), findsOneWidget);
    });

    testWidgets('"Their name" and Done sit above the open keyboard', (WidgetTester tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey<String>('split-add-name')));
      final double keyboard = tester.view.physicalSize.height * 0.4;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.resetViewInsets);
      await tester.settle();
      final double keyboardTop = (tester.view.physicalSize.height - keyboard) / tester.view.devicePixelRatio;
      expect(tester.getRect(find.byKey(const ValueKey<String>('split-name-field'))).bottom, lessThanOrEqualTo(keyboardTop));
      expect(tester.getRect(find.byKey(_done)).bottom, lessThanOrEqualTo(keyboardTop));
    });

    testWidgets('E185: the name field stops at 20 characters, and a blank name keeps it open', (WidgetTester tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey<String>('split-add-name')));
      await tester.enterText(find.byKey(const ValueKey<String>('split-name-field')), 'A' * 25);
      expect(tester.widget<TextField>(find.byKey(const ValueKey<String>('split-name-field'))).controller?.text, 'A' * 20);
      await tester.enterText(find.byKey(const ValueKey<String>('split-name-field')), '  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.settle();
      expect(find.byKey(const ValueKey<String>('split-name-field')), findsOneWidget);
    });

    testWidgets('only the Done key uses signal, with the chips and with the keypad', (WidgetTester tester) async {
      await open(tester);
      await pick(tester, <int>[1, 2]);
      expectSignalOnlyOnDone(tester);
      await tapAndSettle(tester, find.byKey(_row(1)));
      expectSignalOnlyOnDone(tester);
    });

    testWidgets('the title and the slip start on the gutter', (WidgetTester tester) async {
      await open(tester);
      final double sheet = tester.getTopLeft(find.byType(SplitSheet)).dx;
      expect(tester.getTopLeft(find.byKey(const ValueKey<String>('back-well'))).dx - sheet, HisaabSpacing.gutter);
      expect(tester.getTopLeft(find.byKey(const ValueKey<String>('bill-slip'))).dx - sheet, HisaabSpacing.gutter);
    });
  });

  group('SplitSheet with TalkBack', () {
    testWidgets('each share row reads "{name}, {amount in words}"', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester);
      await pick(tester, <int>[1, 2, 3]);
      expect(find.bySemanticsLabel('You, 600 rupees'), findsOneWidget);
      expect(find.bySemanticsLabel('Rahul, 600 rupees'), findsOneWidget);
      expect(find.bySemanticsLabel('1,800 rupees comes back to you'), findsOneWidget);
      expect(find.bySemanticsLabel('Food, 26 Oct, 2,400 rupees paid'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the chips are toggle buttons that say whether they are picked', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester);
      await pick(tester, <int>[1]);
      expect(
        tester.getSemantics(find.byKey(_chip(1))),
        isSemantics(label: 'Rahul', isButton: true, hasSelectedState: true, isSelected: true),
      );
      expect(
        tester.getSemantics(find.byKey(_chip(2))),
        isSemantics(label: 'Priya', isButton: true, hasSelectedState: true, isSelected: false),
      );
      expect(find.bySemanticsLabel('Add a name'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('meets tap-target, label and contrast guidelines', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester);
      await pick(tester, <int>[1, 2]);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('SplitSheet with 9 people keeps Done on screen (E183)', () {
    const List<PinnedCase> cases = <PinnedCase>[
      ...pinnedCases,
      (name: 'foldable landscape', size: TestWindows.foldableLandscape, textScale: 1, bottomInset: 0, features: <DisplayFeature>[]),
      (name: '320x568 at 2x text', size: TestWindows.smallPhone, textScale: 2, bottomInset: 0, features: <DisplayFeature>[]),
      (name: '320x568 at 2x text with a 3-button bar', size: TestWindows.smallPhone, textScale: 2, bottomInset: 48, features: <DisplayFeature>[]),
    ];
    for (final PinnedCase window in cases) {
      testWidgets('with the chips, in the ${window.name} window', (WidgetTester tester) async {
        shares = FakeSharesRepository(people: _people(9));
        setBottomInset(tester, window.bottomInset);
        await open(tester, size: window.size, textScale: window.textScale, features: window.features);
        await pick(tester, List<int>.generate(9, (int i) => i + 1));
        expect(tester.takeException(), isNull);
        expectInside(tester, window, find.byKey(_done));
        expect(tester.getSize(find.byKey(_done)).height, greaterThanOrEqualTo(HisaabSizes.minTouchTarget));
      });

      testWidgets('with the keypad, in the ${window.name} window', (WidgetTester tester) async {
        shares = FakeSharesRepository(people: _people(9));
        setBottomInset(tester, window.bottomInset);
        await open(tester, size: window.size, textScale: window.textScale, features: window.features);
        await pick(tester, List<int>.generate(9, (int i) => i + 1));
        await tapAndSettle(tester, find.byKey(_row(9)));
        expect(tester.takeException(), isNull);
        expectInside(tester, window, find.byKey(_done));
        expectInside(tester, window, find.byKey(const ValueKey<String>('keypad-0')));
        expect(tester.getSize(find.byKey(const ValueKey<String>('keypad-5'))).height, greaterThanOrEqualTo(HisaabSizes.minTouchTarget));
      });
    }
  });
}

/// Expects [finder] to lie wholly inside [window], below a tabletop fold and above the bottom bar.
void expectInside(WidgetTester tester, PinnedCase window, Finder finder) {
  final double top = window.features.isEmpty ? 0 : window.features.first.bounds.bottom;
  final Rect visible = Rect.fromLTRB(0, top, window.size.width, window.size.height - window.bottomInset).inflate(0.5);
  final Rect box = tester.getRect(finder);
  expect(visible.contains(box.topLeft) && visible.contains(box.bottomRight), isTrue, reason: '${window.name}: $box is outside $visible');
}

/// Expects every box filled with `signal` to sit inside the Done key.
void expectSignalOnlyOnDone(WidgetTester tester) {
  final Color signal = HisaabColors.light.signal;
  final Finder signalled = find.byWidgetPredicate((Widget widget) => widget is DecoratedBox && _fill(widget.decoration) == signal);
  expect(signalled, findsWidgets);
  expect(
    find.descendant(of: find.byKey(const ValueKey<String>('split-done')), matching: signalled).evaluate().length,
    signalled.evaluate().length,
  );
}

Color? _fill(Decoration decoration) => switch (decoration) {
  final BoxDecoration box => box.color,
  final ShapeDecoration shape => shape.color,
  _ => null,
};
