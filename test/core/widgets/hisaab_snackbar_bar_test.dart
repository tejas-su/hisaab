import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_bar.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_host.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const String _message = 'Saved ₹2,400 to Food, with a long enough note that it has to wrap on a small phone';

HisaabSnackbar _two(List<String> taps) => HisaabSnackbar(
  message: _message,
  action: HisaabSnackbarAction(label: 'Undo', onPressed: () => taps.add('undo')),
  secondAction: HisaabSnackbarAction(label: 'Split', onPressed: () => taps.add('split')),
);

Future<void> _pumpHost(WidgetTester tester, HisaabSnackbar snackbar, {Size? size, double textScale = 1}) async {
  await pumpApp(
    tester,
    Scaffold(body: HisaabSnackbarHost(child: const SizedBox.expand())),
    size: size ?? TestWindows.phone,
    textScale: textScale,
  );
  HisaabSnackbarHost.of(tester.element(find.byType(SizedBox).last)).show(snackbar);
  await tester.pumpAndSettle();
}

void main() {
  group('HisaabSnackbarBar with a second action', () {
    testWidgets('draws Split before Undo', (WidgetTester tester) async {
      await _pumpHost(tester, _two(<String>[]));

      expect(tester.getTopLeft(find.text('Split')).dx, lessThan(tester.getTopLeft(find.text('Undo')).dx));
    });

    testWidgets('tapping Split runs it once and closes the bar', (WidgetTester tester) async {
      final List<String> taps = <String>[];
      await _pumpHost(tester, _two(taps));

      await tester.tap(find.text('Split'));
      await tester.pumpAndSettle();

      expect(taps, <String>['split']);
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('tapping Undo runs it once and closes the bar', (WidgetTester tester) async {
      final List<String> taps = <String>[];
      await _pumpHost(tester, _two(taps));

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(taps, <String>['undo']);
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('both are buttons labelled by their text', (WidgetTester tester) async {
      await _pumpHost(tester, _two(<String>[]));

      for (final String label in <String>['Split', 'Undo']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          matchesSemantics(label: label, isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true),
        );
      }
    });

    testWidgets('at 320dp and 2x text the message wraps and both targets stay 48dp', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pumpHost(tester, _two(<String>[]), size: TestWindows.smallPhone, textScale: 2);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text(_message)).height, greaterThan(tester.getSize(find.text('Undo')).height * 2));
      final Rect split = tester.getRect(find.text('Split'));
      final Rect undo = tester.getRect(find.text('Undo'));
      expect(split.right, lessThanOrEqualTo(undo.left));
      expect(tester.getRect(find.text(_message)).right, lessThanOrEqualTo(split.left));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('with no second action the bar is the single-action bar', (WidgetTester tester) async {
      await _pumpHost(
        tester,
        HisaabSnackbar(
          message: 'Deleted ₹250',
          action: HisaabSnackbarAction(label: 'Undo', onPressed: () {}),
        ),
      );

      expect(find.text('Split'), findsNothing);
      expect(find.text('Undo'), findsOneWidget);
    });
  });
}
