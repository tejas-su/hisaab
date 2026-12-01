import 'package:hisaab/add_entry/add_entry.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_event.dart';
import 'package:hisaab/add_entry/presentation/widgets/more_categories_step.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/extensions/build_context_extensions.dart';
import 'package:hisaab/core/usecases/use_case.dart';
import 'package:hisaab/add_entry/presentation/widgets/more_category_well.dart';
import 'package:hisaab/core/widgets/category_tile.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fake_services.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());
  tearDown(() => services.dispose());

  List<Category> ownCategories(int count) => <Category>[
        for (int i = 0; i < count; i++)
          Category(id: 20 + i, key: 'own_${20 + i}', iconKey: 'tag', kind: EntryKind.spent, sort: 8 + i, customName: 'C$i'),
      ];
  List<Category> withOwn(int count) => <Category>[...seedCategories, ...ownCategories(count)];

  AddEntryBloc newBloc(
    List<Category> categories, {
    Option<CycleSummary> summary = const Option<CycleSummary>.none(),
    Option<Entry> editing = const Option<Entry>.none(),
  }) =>
      AddEntryBloc(
        saveEntry: SaveEntry(ledger: services.ledger, recurring: services.recurring, shares: services.shares, clock: services.clock),
        deleteEntry: DeleteEntry(ledger: services.ledger),
        addOwnCategory: AddOwnCategory(categories: services.categories),
        haptics: services.haptics,
        clock: services.clock,
        categories: categories,
        summary: summary,
        editing: editing,
      );

  group('MoreCategoriesStep (FR-AD-9, D225)', () {
    Future<AddEntryBloc> pumpStep(WidgetTester tester, AddEntryState Function(EntryForm form) stateOf, {required int own, String typed = '', Size size = TestWindows.phone, double textScale = 1}) async {
      final AddEntryBloc bloc = await tester.buildBloc(() => newBloc(withOwn(own)));
      addTearDown(bloc.close);
      final EntryForm form = EntryForm(
        kind: EntryKind.spent,
        rupees: 250,
        date: WorkedExample.today,
        today: WorkedExample.today,
        earliestDate: WorkedExample.today,
        tiles: <Category>[...seedCategories.where((Category c) => c.kind == EntryKind.spent), ...ownCategories(own)],
        step: AddEntryStep.more,
        draftName: typed,
      );
      await pumpApp(
        tester,
        BlocProvider<AddEntryBloc>.value(value: bloc, child: Scaffold(body: MoreCategoriesStep(state: stateOf(form)))),
        size: size,
        textScale: textScale,
      );
      return bloc;
    }

    testWidgets('tapping Back returns to the grid', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final AddEntryBloc bloc = await pumpStep(tester, AddEntryEditing.new, own: 5);
      bloc.add(const AddEntryMoreOpened());
      await tester.settle();
      await tester.tap(find.bySemanticsLabel('Back to categories'));
      await tester.settle();
      expect(bloc.state.form.step, AddEntryStep.category);
      handle.dispose();
    });

    testWidgets('with no name: the name box, Your own (#4 onward), then the ready-made groups (D226)', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5);
      expect(find.byKey(const ValueKey<String>('more-name')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tile-own_22')), findsNothing);
      final double fourth = tester.getTopLeft(find.byKey(const ValueKey<String>('tile-own_23'))).dx;
      final double fifth = tester.getTopLeft(find.byKey(const ValueKey<String>('tile-own_24'))).dx;
      expect(fifth, greaterThan(fourth));
      expect(find.text('Food and drink'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('word-chai')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('word-cab')), findsNothing);
    });

    testWidgets('the name box is not focused when the sheet opens', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5);
      expect(tester.widget<TextField>(find.byKey(const ValueKey<String>('more-name'))).autofocus, isFalse);
    });

    testWidgets('the name box has the hairline fill, so it shows on the sheet', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5);
      final Finder box = find.byKey(const ValueKey<String>('more-name'));
      final InputDecorator decorator = tester.widget<InputDecorator>(find.descendant(of: box, matching: find.byType(InputDecorator)));
      expect(decorator.decoration.filled, isTrue);
      expect(decorator.decoration.fillColor, tester.element(box).colors.hairline);
    });

    testWidgets('tapping outside the name box puts the keyboard away', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5);
      final Finder box = find.byKey(const ValueKey<String>('more-name'));
      await tester.tap(box);
      await tester.settle();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('What was it for?'));
      await tester.settle();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('typing sends the name to the bloc', (WidgetTester tester) async {
      final AddEntryBloc bloc = await pumpStep(tester, AddEntryEditing.new, own: 5);
      await tester.enterText(find.byKey(const ValueKey<String>('more-name')), 'ch');
      await tester.settle();
      expect(bloc.state.form.draftName, 'ch');
    });

    testWidgets('"ch" shows Chai and Save in "ch", with the icon line', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5, typed: 'ch');
      expect(find.byKey(const ValueKey<String>('word-chai')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('word-gym')), findsNothing);
      expect(find.byKey(const ValueKey<String>('save-typed')), findsOneWidget);
      expect(find.text('Save in ch'), findsOneWidget);
    });

    testWidgets('"cab" shows Travel and says why', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 5, typed: 'cab');
      expect(find.byKey(const ValueKey<String>('tile-travel')), findsOneWidget);
      expect(find.text('Cab is in Travel'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('save-typed')), findsNothing);
    });

    testWidgets('looks like the icon picker: a Your own heading over compact wells (D225)', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpStep(tester, AddEntryEditing.new, own: 5);
      expect(find.byType(CategoryTile), findsNothing);
      expect(find.byType(MoreCategoryWell), findsWidgets);
      expect(tester.getSemantics(find.text('Your own')).flagsCollection.isHeader, isTrue);
      expect(tester.getSize(find.byKey(const ValueKey<String>('tile-own_23'))).height, 64);
      expect(find.bySemanticsLabel('C3. Save'), findsOneWidget);
      expect(find.bySemanticsLabel('Chai. Save'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('while saving, the tapped tile is flashed and no tile takes taps (FR-AD-5)', (WidgetTester tester) async {
      await pumpStep(tester, (EntryForm form) => AddEntrySaving(form, categoryId: 23), own: 5);
      final MoreCategoryWell tile = tester.widget<MoreCategoryWell>(find.byKey(const ValueKey<String>('tile-own_23')));
      expect((tile.flashed, tile.onPressed), (true, null));
    });

    testWidgets('a failed save says so and the tiles take taps again (FR-AD-6)', (WidgetTester tester) async {
      await pumpStep(tester, (EntryForm form) => AddEntryEditing(form, failed: true), own: 5);
      expect(find.text("Couldn't save. Try again."), findsOneWidget);
      expect(tester.widget<MoreCategoryWell>(find.byKey(const ValueKey<String>('tile-own_23'))).onPressed, isNotNull);
    });

    testWidgets('at 12 own: no name box, no words, and one line says 12 is the most', (WidgetTester tester) async {
      await pumpStep(tester, AddEntryEditing.new, own: 12);
      expect(find.byKey(const ValueKey<String>('more-name')), findsNothing);
      expect(find.byKey(const ValueKey<String>('word-chai')), findsNothing);
      expect(find.byKey(const ValueKey<String>('tile-own_31')), findsOneWidget);
      expect(find.text('12 of your own is the most. Hide one in Settings to make room.'), findsOneWidget);
    });

    for (final (String name, Size size, double scale) in <(String, Size, double)>[
      ('a phone', TestWindows.phone, 1),
      ('a 320dp phone at 2× text', TestWindows.smallPhone, 2),
      ('a phone on its side', TestWindows.phoneLandscape, 1),
    ]) {
      testWidgets('the whole sheet fits on $name, the last word reachable by scrolling', (WidgetTester tester) async {
        await pumpStep(tester, AddEntryEditing.new, own: 5, size: size, textScale: scale);
        await tester.ensureVisible(find.byKey(const ValueKey<String>('word-books')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the tray with More (FR-AD-9, D225)', () {
    late CycleSummary summary;

    setUp(() async {
      summary = (await services.getCycleSummary(const NoParams()).run()).getOrElse((Failure f) => fail(f.message));
    });

    Future<void> openOnGrid(WidgetTester tester, List<Category> categories) async {
      final AddEntryBloc bloc = newBloc(categories, summary: Option<CycleSummary>.of(summary));
      await pumpApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (BuildContext context) =>
                Center(child: TextButton(onPressed: () => AddEntryTray.show(context, bloc), child: const Text('open'))),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      for (final String key in '250'.split('')) {
        await tester.tap(find.byKey(ValueKey<String>('keypad-$key')));
      }
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('add-next')));
      await tester.pumpAndSettle();
    }

    Future<void> tapMore(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const ValueKey<String>('more-categories')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('more-categories')));
      await tester.pumpAndSettle();
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    testWidgets('More, then an extra, saves the entry there and the tray closes', (WidgetTester tester) async {
      await openOnGrid(tester, withOwn(5));
      await tapMore(tester);
      await tester.tap(find.byKey(const ValueKey<String>('tile-own_24')));
      await settle(tester);
      expect(services.ledger.saved.last.categoryId, 24);
      expect(find.byKey(const ValueKey<String>('tile-own_24')), findsNothing);
    });

    testWidgets('More, then typing "food", then Food saves in Food and makes no category (E43)', (WidgetTester tester) async {
      await openOnGrid(tester, withOwn(5));
      await tapMore(tester);
      await tester.enterText(find.byKey(const ValueKey<String>('more-name')), 'food');
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('tile-food')));
      await settle(tester);
      expect(services.ledger.saved.last.categoryId, SeedCategoryIds.food);
      expect(services.categories.categories.where((Category c) => c.isOwn), isEmpty);
    });

    testWidgets('More, then Chai, makes Chai and saves in it; the tray closes (D226)', (WidgetTester tester) async {
      await openOnGrid(tester, withOwn(5));
      await tapMore(tester);
      await tester.tap(find.byKey(const ValueKey<String>('word-chai')));
      await settle(tester);
      final Category chai = services.categories.categories.singleWhere((Category c) => c.customName == 'Chai');
      expect(services.ledger.saved.last.categoryId, chai.id);
      expect(find.byKey(const ValueKey<String>('word-chai')), findsNothing);
    });

    testWidgets('More, then typing "Chai stall", then Save in it, makes it and saves (D226)', (WidgetTester tester) async {
      await openOnGrid(tester, withOwn(5));
      await tapMore(tester);
      await tester.enterText(find.byKey(const ValueKey<String>('more-name')), 'Chai stall');
      await settle(tester);
      await tester.ensureVisible(find.byKey(const ValueKey<String>('save-typed')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('save-typed')));
      await settle(tester);
      final Category stall = services.categories.categories.singleWhere((Category c) => c.customName == 'Chai stall');
      expect(services.ledger.saved.last.categoryId, stall.id);
    });

    testWidgets('system back on More returns to the grid with the amount kept', (WidgetTester tester) async {
      await openOnGrid(tester, withOwn(5));
      await tapMore(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('more-categories')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tile-food')), findsOneWidget);
    });
  });
}
