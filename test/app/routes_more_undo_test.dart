import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hisaab/app/hisaab_app.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_services.dart';
import '../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

// why: pumpAndSettle runs Home's drain to the end, which outlasts the 4 s notice; short
// steps let the tray close and keep the notice on screen.
Future<void> _closeTray(WidgetTester tester) async {
  for (int i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// FR-AD-9 AC-8, FR-PO-1: a tap on the More sheet that made a category shows the saved notice,
/// whose Undo also hides that category.
void main() {
  late FakeServices services;

  tearDown(() => services.dispose());

  Future<void> bootHomeWithFourOwn(WidgetTester tester) async {
    services = FakeServices();
    await tester.runAsync(() async {
      for (final String name in <String>['Petrol', 'Kids', 'Pets', 'Gym']) {
        await services.categories.addOwn(name: name, iconKey: 'tag').run();
      }
      await loadAppFonts();
    });
    tester.view
      ..physicalSize = TestWindows.phone
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(HisaabApp(getIt: services.register(GetIt.asNewInstance())));
    await _settle(tester);
  }

  Future<void> onMore(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('add-key')));
    await _settle(tester);
    for (final String digit in '250'.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey<String>('add-next')));
    await _settle(tester);
    await tester.ensureVisible(find.byKey(const ValueKey<String>('more-categories')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('more-categories')));
    await _settle(tester);
  }

  testWidgets('a word tap that made Chai says "Saved ₹250 to Chai"; Undo removes the entry and hides Chai', (WidgetTester tester) async {
    await bootHomeWithFourOwn(tester);
    await onMore(tester);
    await tester.tap(find.byKey(const ValueKey<String>('word-chai')));
    await _closeTray(tester);

    final Category chai = services.categories.categories.singleWhere((Category c) => c.customName == 'Chai');
    expect(services.ledger.entries.where((Entry e) => e.categoryId == chai.id), hasLength(1));
    expect(find.text('Saved ₹250 to Chai'), findsOneWidget);
    expect(find.text('Split'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);

    expect(services.ledger.entries.where((Entry e) => e.categoryId == chai.id), isEmpty);
    expect(services.categories.categories.singleWhere((Category c) => c.id == chai.id).hidden, isTrue);
  });

  testWidgets('Undo after a tap on a category the user already has keeps that category', (WidgetTester tester) async {
    await bootHomeWithFourOwn(tester);
    await onMore(tester);
    final Category gym = services.categories.categories.last;
    await tester.tap(find.byKey(ValueKey<String>('tile-${gym.key}')));
    await _closeTray(tester);

    expect(find.text('Saved ₹250 to Gym'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await _settle(tester);

    expect(services.ledger.entries.where((Entry e) => e.categoryId == gym.id), isEmpty);
    expect(services.categories.categories.singleWhere((Category c) => c.id == gym.id).hidden, isFalse);
  });
}
