import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_bloc.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_event.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_state.dart';
import 'package:hisaab/add_entry/presentation/widgets/category_step.dart';
import 'package:hisaab/add_entry/presentation/widgets/split_row.dart';
import 'package:hisaab/core/design/hisaab_colors.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/widgets/category_tile.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fake_services.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('while saving, the tapped tile is flashed ink and no tile takes taps (FR-AD-5, FR-AD-6)', (WidgetTester tester) async {
    final FakeServices services = FakeServices();
    addTearDown(services.dispose);
    final AddEntryBloc bloc = await tester.buildBloc(
      () => AddEntryBloc(
        saveEntry: SaveEntry(ledger: services.ledger, recurring: services.recurring, shares: services.shares, clock: services.clock),
        deleteEntry: DeleteEntry(ledger: services.ledger),
        addOwnCategory: AddOwnCategory(categories: services.categories),
        haptics: services.haptics,
        clock: services.clock,
        categories: seedCategories,
      ),
    );
    addTearDown(bloc.close);
    final EntryForm form = EntryForm(
      kind: EntryKind.spent,
      rupees: 60,
      date: WorkedExample.today,
      today: WorkedExample.today,
      earliestDate: WorkedExample.today,
      tiles: seedCategories.where((Category c) => c.kind == EntryKind.spent).toList(),
      step: AddEntryStep.category,
    );
    await pumpApp(
      tester,
      BlocProvider<AddEntryBloc>.value(
        value: bloc,
        child: Scaffold(body: CategoryStep(state: AddEntrySaving(form, categoryId: SeedCategoryIds.food))),
      ),
    );
    final CategoryTile food = tester.widget<CategoryTile>(find.byKey(const ValueKey<String>('tile-food')));
    expect(food.flashed, isTrue);
    expect(food.onPressed, isNull);
    final Container surface = tester.widget<Container>(
      find.descendant(of: find.byKey(const ValueKey<String>('tile-food')), matching: find.byType(Container)).first,
    );
    expect((surface.decoration! as ShapeDecoration).color, HisaabColors.light.ink);
  });

  group('chip row alignment', () {
    Future<void> pumpStep(WidgetTester tester, {Option<Entry> editing = const Option<Entry>.none(), Size size = TestWindows.phone, double textScale = 1}) async {
      final FakeServices services = FakeServices();
      addTearDown(services.dispose);
      final AddEntryBloc bloc = await tester.buildBloc(
        () => AddEntryBloc(
          saveEntry: SaveEntry(ledger: services.ledger, recurring: services.recurring, shares: services.shares, clock: services.clock),
          deleteEntry: DeleteEntry(ledger: services.ledger),
          addOwnCategory: AddOwnCategory(categories: services.categories),
          haptics: services.haptics,
          clock: services.clock,
          categories: seedCategories,
        ),
      );
      addTearDown(bloc.close);
      final EntryForm form = EntryForm(
        kind: EntryKind.spent,
        rupees: 60,
        date: WorkedExample.today,
        today: WorkedExample.today,
        earliestDate: WorkedExample.today.addDays(-30),
        tiles: seedCategories.where((Category c) => c.kind == EntryKind.spent).toList(),
        step: AddEntryStep.category,
        editing: editing,
      );
      await pumpApp(
        tester,
        BlocProvider<AddEntryBloc>.value(value: bloc, child: Scaffold(body: CategoryStep(state: AddEntryEditing(form)))),
        size: size,
        textScale: textScale,
      );
    }

    double tilesLeft(WidgetTester tester) => tester.getTopLeft(find.byKey(const ValueKey<String>('tile-food'))).dx;
    double tilesRight(WidgetTester tester) => tester.getTopRight(find.byKey(const ValueKey<String>('tile-bills'))).dx;

    for (final (String name, Size size, double scale) in <(String, Size, double)>[
      ('a phone', TestWindows.phone, 1),
      ('a 320dp phone at 1.5× text', TestWindows.smallPhone, 1.5),
    ]) {
      testWidgets('the date and note chips span exactly the tiles\' width on $name', (WidgetTester tester) async {
        await pumpStep(tester, size: size, textScale: scale);
        expect(tester.getTopLeft(find.byKey(const ValueKey<String>('date-chip'))).dx, tilesLeft(tester));
        expect(tester.getTopRight(find.byKey(const ValueKey<String>('note-chip'))).dx, tilesRight(tester));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Back draws a 40dp well on the tiles\' left edge, inside a 48dp tap target', (WidgetTester tester) async {
      await pumpStep(tester);
      final Finder well = find.byKey(const ValueKey<String>('back-to-amount-well'));
      expect(tester.getSize(find.byKey(const ValueKey<String>('back-to-amount'))), const Size(48, 48));
      expect(tester.getSize(well), const Size(40, 40));
      expect(tester.getTopLeft(well).dx, tilesLeft(tester));
    });

    testWidgets('the open note field also ends on the tiles\' edge', (WidgetTester tester) async {
      await pumpStep(tester);
      await tester.tap(find.byKey(const ValueKey<String>('note-chip')));
      await tester.pump();
      expect(tester.getTopRight(find.byKey(const ValueKey<String>('note-field'))).dx, tilesRight(tester));
    });

    testWidgets('editing: Delete starts its own line on the tiles\' left edge', (WidgetTester tester) async {
      await pumpStep(tester, editing: Option<Entry>.of(WorkedExample.entries[3]));
      final Offset delete = tester.getTopLeft(find.byKey(const ValueKey<String>('delete-entry')));
      expect(delete.dx, tilesLeft(tester));
      expect(delete.dy, greaterThan(tester.getBottomLeft(find.byKey(const ValueKey<String>('note-chip'))).dy));
      expect(tester.getTopRight(find.byKey(const ValueKey<String>('note-chip'))).dx, tilesRight(tester));
    });

    testWidgets('editing fits all three chips on a 320dp phone at 2× text', (WidgetTester tester) async {
      await pumpStep(tester, editing: Option<Entry>.of(WorkedExample.entries[3]), size: TestWindows.smallPhone, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(tester.getTopRight(find.byKey(const ValueKey<String>('note-chip'))).dx, tilesRight(tester));
    });
  });

  group('own categories past the grid (FR-AD-9, D225)', () {
    late FakeServices services;
    late AddEntryBloc bloc;
    final List<Category> builtIn = seedCategories.where((Category c) => c.kind == EntryKind.spent).toList();
    List<Category> ownCategories(int count) => <Category>[
          for (int i = 0; i < count; i++)
            Category(id: 20 + i, key: 'own_${20 + i}', iconKey: 'tag', kind: EntryKind.spent, sort: 8 + i, customName: 'C$i'),
        ];

    Future<void> pumpGrid(WidgetTester tester, int own) async {
      services = FakeServices();
      addTearDown(services.dispose);
      bloc = await tester.buildBloc(
        () => AddEntryBloc(
          saveEntry: SaveEntry(ledger: services.ledger, recurring: services.recurring, shares: services.shares, clock: services.clock),
          deleteEntry: DeleteEntry(ledger: services.ledger),
          addOwnCategory: AddOwnCategory(categories: services.categories),
          haptics: services.haptics,
          clock: services.clock,
          categories: <Category>[...seedCategories, ...ownCategories(own)],
        ),
      );
      addTearDown(bloc.close);
      final EntryForm form = EntryForm(
        kind: EntryKind.spent,
        rupees: 250,
        date: WorkedExample.today,
        today: WorkedExample.today,
        earliestDate: WorkedExample.today,
        tiles: <Category>[...builtIn, ...ownCategories(own)],
        step: AddEntryStep.category,
      );
      await pumpApp(tester, BlocProvider<AddEntryBloc>.value(value: bloc, child: Scaffold(body: CategoryStep(state: AddEntryEditing(form)))));
    }

    const ValueKey<String> more = ValueKey<String>('more-categories');
    testWidgets('with 3 own, More follows them and reads "More categories" (D227)', (WidgetTester tester) async {
      await pumpGrid(tester, 3);
      expect(find.byType(CategoryTile), findsNWidgets(12));
      expect(find.byKey(const ValueKey<String>('tile-own_22')), findsOneWidget);
      expect(tester.widget<CategoryTile>(find.byKey(more)).semanticLabel, 'More categories');
    });

    testWidgets('tapping More with 3 own opens the More sheet (D227)', (WidgetTester tester) async {
      await pumpGrid(tester, 3);
      await tester.tap(find.byKey(more));
      await tester.settle();
      expect(bloc.state.form.step, AddEntryStep.more);
    });

    testWidgets('with no own, More sits right after the 8 (D227)', (WidgetTester tester) async {
      await pumpGrid(tester, 0);
      expect(find.byType(CategoryTile), findsNWidgets(9));
      expect(find.byKey(more), findsOneWidget);
    });

    testWidgets('with 4 own, slot 12 is More and own #4 is not on the grid', (WidgetTester tester) async {
      await pumpGrid(tester, 4);
      expect(find.byType(CategoryTile), findsNWidgets(12));
      expect(find.byKey(more), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tile-own_22')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('tile-own_23')), findsNothing);
      expect(find.byKey(const ValueKey<String>('own-categories-full')), findsNothing);
    });

    testWidgets('More reads "More categories, 2 more"', (WidgetTester tester) async {
      await pumpGrid(tester, 5);
      expect(tester.widget<CategoryTile>(find.byKey(more)).semanticLabel, 'More categories, 2 more');
    });

    testWidgets('tapping More opens the More step', (WidgetTester tester) async {
      await pumpGrid(tester, 5);
      await tester.tap(find.byKey(more));
      await tester.settle();
      expect(bloc.state.form.step, AddEntryStep.more);
    });
  });

  group('the split row (FR-PO-2)', () {
    final Entry chai = WorkedExample.entries[3];

    Future<void> pumpTray(WidgetTester tester, Option<Entry> editing) async {
      final FakeServices services = FakeServices();
      addTearDown(services.dispose);
      final AddEntryBloc bloc = await tester.buildBloc(
        () => AddEntryBloc(
          saveEntry: SaveEntry(ledger: services.ledger, recurring: services.recurring, shares: services.shares, clock: services.clock),
          deleteEntry: DeleteEntry(ledger: services.ledger),
          addOwnCategory: AddOwnCategory(categories: services.categories),
          haptics: services.haptics,
          clock: services.clock,
          categories: seedCategories,
          editing: editing,
        ),
      );
      addTearDown(bloc.close);
      await tester.runAsync(() => bloc.dispatch(const AddEntryNextPressed()));
      await pumpApp(
        tester,
        BlocProvider<AddEntryBloc>.value(
          value: bloc,
          child: Scaffold(body: BlocBuilder<AddEntryBloc, AddEntryState>(builder: (_, AddEntryState state) => CategoryStep(state: state))),
        ),
      );
    }

    testWidgets('a new tray never shows it (entry speed)', (WidgetTester tester) async {
      await pumpTray(tester, const Option<Entry>.none());
      expect(find.byType(SplitRow), findsNothing);
    });

    testWidgets('an edit tray shows it, and a tap closes the tray on the entry', (WidgetTester tester) async {
      await pumpTray(tester, Option<Entry>.of(chai));
      expect(find.text('Some was for others'), findsOneWidget);
      await tester.tap(find.byType(SplitRow));
      await tester.settle();
      final AddEntryState state = tester.element(find.byType(CategoryStep)).read<AddEntryBloc>().state;
      expect(state, isA<AddEntryFinished>().having((AddEntryFinished s) => s.split, 'split', Option<Entry>.of(chai)));
    });

    testWidgets('an edit tray of a split entry says "Split with 3"', (WidgetTester tester) async {
      final Entry split = chai.withShares(<EntryShare>[
        for (int id = 1; id <= 3; id++) EntryShare(personId: id, amount: Money.fromMajor(10)),
      ]);
      await pumpTray(tester, Option<Entry>.of(split));
      expect(find.text('Split with 3'), findsOneWidget);
    });

    testWidgets('an edit tray of a bill the app posted has no row', (WidgetTester tester) async {
      final Entry bill = Entry(
        id: 50,
        amount: Money.fromMajor(15000),
        kind: EntryKind.spent,
        categoryId: SeedCategoryIds.home,
        date: WorkedExample.today,
        createdAt: WorkedExample.now,
        recurringId: WorkedExample.rent.id,
      );
      await pumpTray(tester, Option<Entry>.of(bill));
      expect(find.byType(SplitRow), findsNothing);
    });

    testWidgets('the tiles keep their places with and without the row', (WidgetTester tester) async {
      await pumpTray(tester, const Option<Entry>.none());
      final Offset fresh = tester.getTopLeft(find.byKey(const ValueKey<String>('tile-food')));
      await pumpTray(tester, Option<Entry>.of(chai));
      expect(find.byType(SplitRow), findsOneWidget);
      expect(tester.getTopLeft(find.byKey(const ValueKey<String>('tile-food'))), fresh);
    });
  });
}
