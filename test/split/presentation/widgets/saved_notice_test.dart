import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_bar.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_host.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/widgets/saved_notice.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures/habits/chai_habit.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final Category food = seedCategories.firstWhere((Category c) => c.id == SeedCategoryIds.food);
  final Entry saved = entryAt(900, food, 2400, DateTime(2026, 10, 26, 21, 30));
  late List<String> taps;

  setUp(() => taps = <String>[]);

  /// Pumps a host and shows the notice from below it.
  Future<void> pumpShown(WidgetTester tester, {bool talkBack = false, Size size = TestWindows.phone, double textScale = 1}) async {
    if (talkBack) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await pumpApp(
      tester,
      Scaffold(
        body: HisaabSnackbarHost(
          child: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                key: const ValueKey<String>('show'),
                onPressed: () => SavedNotice.show(
                  context,
                  entry: saved,
                  category: 'Food',
                  onSplit: () => taps.add('split'),
                  onUndo: () => taps.add('undo'),
                ),
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
      ),
      size: size,
      textScale: textScale,
    );
    await tester.tap(find.byKey(const ValueKey<String>('show')));
    await tester.pumpAndSettle();
  }

  group('SavedNotice (FR-PO-1)', () {
    testWidgets('shows Saved ₹2,400 to Food with Split before Undo', (WidgetTester tester) async {
      await pumpShown(tester);
      expect(find.text('Saved ₹2,400 to Food'), findsOneWidget);
      expect(tester.getRect(find.text('Split')).left, lessThan(tester.getRect(find.text('Undo')).left));
    });

    testWidgets('TalkBack hears Saved 2,400 rupees to Food', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpShown(tester);
      expect(find.bySemanticsLabel('Saved 2,400 rupees to Food'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Undo runs onUndo once and closes the bar', (WidgetTester tester) async {
      await pumpShown(tester);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(taps, <String>['undo']);
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('Split runs onSplit once and closes the bar', (WidgetTester tester) async {
      await pumpShown(tester);
      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();
      expect(taps, <String>['split']);
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('goes after 4 s', (WidgetTester tester) async {
      await pumpShown(tester);
      await tester.pump(HisaabSnackbarHost.visibleFor);
      await tester.pumpAndSettle();
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('with TalkBack on, the bar stays until dismissed (D105)', (WidgetTester tester) async {
      await pumpShown(tester, talkBack: true);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('Saved ₹2,400 to Food'), findsOneWidget);
    });

    testWidgets('small phone at 2× text size does not overflow', (WidgetTester tester) async {
      await pumpShown(tester, size: TestWindows.smallPhone, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('Split'), findsOneWidget);
    });
  });
}
