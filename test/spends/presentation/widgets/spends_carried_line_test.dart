import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/spends/presentation/widgets/spends_carried_line.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  Future<void> pump(WidgetTester tester, int rupees, {String from = 'September', Size size = TestWindows.phone, double textScale = 1}) => pumpApp(
        tester,
        Scaffold(body: ListView(children: <Widget>[SpendsCarriedLine(carriedIn: Money.fromMajor(rupees), from: from)])),
        size: size,
        textScale: textScale,
      );

  group('SpendsCarriedLine (FR-SP-4b, BR-26)', () {
    testWidgets('a leftover reads carried in, with the spoken amount for TalkBack', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, 4400);
      expect(find.text('₹4,400 carried in from September.'), findsOneWidget);
      expect(find.bySemanticsLabel('4,400 rupees carried in from September.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a shortfall reads short, never a sign', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, -3100);
      expect(find.text('₹3,100 short, carried in from September.'), findsOneWidget);
      expect(find.bySemanticsLabel('3,100 rupees short, carried in from September.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('nothing carried draws nothing', (WidgetTester tester) async {
      await pump(tester, 0);
      expect(find.textContaining('carried in'), findsNothing);
    });

    testWidgets('a weekly label stays on one line: its spaces do not break', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, 4400, from: '19 Oct – 25 Oct');
      expect(find.text('₹4,400 carried in from 19 Oct – 25 Oct.'), findsOneWidget);
      expect(find.bySemanticsLabel('4,400 rupees carried in from 19 Oct – 25 Oct.'), findsOneWidget);
      semantics.dispose();
    });

    for (final (String name, Size size) in <(String, Size)>[
      ('smallPhone', TestWindows.smallPhone),
      ('phone', TestWindows.phone),
      ('phoneLandscape', TestWindows.phoneLandscape),
      ('foldableUnfolded', TestWindows.foldableUnfolded),
      ('tablet', TestWindows.tablet),
    ]) {
      for (final double scale in <double>[1, 1.5, 2]) {
        testWidgets('holds on $name at ${scale}x text', (WidgetTester tester) async {
          await pump(tester, -125000, from: '19 Oct – 25 Oct', size: size, textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
