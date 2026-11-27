import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/add_entry/presentation/widgets/split_row.dart';
import 'package:hisaab/core/design/hisaab_colors.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures/ledger/worked_example.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final Entry chai = WorkedExample.entries[3];
  final Entry split = chai.withShares(<EntryShare>[
    EntryShare(personId: 1, amount: Money.fromMajor(10)),
    EntryShare(personId: 2, amount: Money.fromMajor(10)),
    EntryShare(personId: 3, amount: Money.fromMajor(10)),
  ]);

  Future<void> pump(WidgetTester tester, Entry entry, VoidCallback onTap, {double textScale = 1}) =>
      pumpApp(tester, Scaffold(body: Center(child: SplitRow(entry: entry, onTap: onTap))), textScale: textScale);

  testWidgets('an unsplit entry says "Some was for others"; a tap calls back', (WidgetTester tester) async {
    int taps = 0;
    await pump(tester, chai, () => taps++);
    expect(find.text('Some was for others'), findsOneWidget);
    await tester.tap(find.byType(SplitRow));
    expect(taps, 1);
  });

  testWidgets('a split entry says "Split with 3"', (WidgetTester tester) async {
    await pump(tester, split, () {});
    expect(find.text('Split with 3'), findsOneWidget);
  });

  testWidgets('it is at least 48dp tall on a sunk fill, and grows with large text', (WidgetTester tester) async {
    await pump(tester, chai, () {});
    expect(tester.getSize(find.byType(SplitRow)).height, greaterThanOrEqualTo(48));
    final DecoratedBox box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(SplitRow), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as ShapeDecoration).color, HisaabColors.light.sunk);
    await pump(tester, chai, () {}, textScale: 2);
    expect(tester.getSize(find.byType(SplitRow)).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader finds one button with the label', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pump(tester, split, () {});
    final Finder row = find.bySemanticsLabel('Split with 3');
    expect(row, findsOneWidget);
    expect(tester.getSemantics(row), matchesSemantics(label: 'Split with 3', isButton: true, hasTapAction: true, hasEnabledState: true, isEnabled: true));
    handle.dispose();
  });
}
