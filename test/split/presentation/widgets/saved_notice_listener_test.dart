import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_bar.dart';
import 'package:hisaab/core/widgets/hisaab_snackbar_host.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/bloc/saved_notice_bloc.dart';
import 'package:hisaab/split/presentation/bloc/saved_notice_event.dart';
import 'package:hisaab/split/presentation/widgets/saved_notice_listener.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_category_repository.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fixtures/habits/chai_habit.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final Category food = seedCategories.firstWhere((Category c) => c.id == SeedCategoryIds.food);
  final Entry saved = entryAt(900, food, 2400, DateTime(2026, 10, 26, 21, 30));
  late FakeLedgerRepository ledger;
  late SavedNoticeBloc bloc;
  late List<Entry> splits;

  setUp(() {
    ledger = FakeLedgerRepository(<Entry>[saved]);
    bloc = SavedNoticeBloc(
      deleteEntry: DeleteEntry(ledger: ledger),
      setHidden: SetCategoryHidden(categories: FakeCategoryRepository(seedCategories)),
      haptics: FakeHaptics(),
    );
    splits = <Entry>[];
  });

  tearDown(() async {
    await bloc.close();
    await ledger.dispose();
  });

  Future<void> pumpOffered(WidgetTester tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: BlocProvider<SavedNoticeBloc>.value(
          value: bloc,
          child: HisaabSnackbarHost(child: SavedNoticeListener(onSplit: splits.add, child: const SizedBox.expand())),
        ),
      ),
    );
    bloc.add(SavedNoticeOffered(entry: saved, category: food));
    await tester.settle();
  }

  group('SavedNoticeListener (FR-PO-1)', () {
    testWidgets('shows nothing until a save is offered', (WidgetTester tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: BlocProvider<SavedNoticeBloc>.value(
            value: bloc,
            child: HisaabSnackbarHost(child: SavedNoticeListener(onSplit: splits.add, child: const SizedBox.expand())),
          ),
        ),
      );
      expect(find.byType(HisaabSnackbarBar), findsNothing);
    });

    testWidgets('shows Saved ₹2,400 to Food with Split and Undo for a new save', (WidgetTester tester) async {
      await pumpOffered(tester);
      expect(find.text('Saved ₹2,400 to Food'), findsOneWidget);
      expect(find.text('Split'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('Undo deletes the entry and announces Undone', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpOffered(tester);
      await tester.tap(find.text('Undo'));
      await tester.settle();
      expect(ledger.entries, isEmpty);
      expect(find.byType(HisaabSnackbarBar), findsNothing);
      handle.dispose();
    });

    testWidgets('a failed Undo says Couldn\'t save and keeps the entry', (WidgetTester tester) async {
      await pumpOffered(tester);
      ledger.failure = const EntryNotFoundFailure('gone');
      await tester.tap(find.text('Undo'));
      await tester.settle();
      ledger.failure = null;
      expect(ledger.entries, <Entry>[saved]);
      expect(find.text("Couldn't save. Try again."), findsOneWidget);
    });

    testWidgets('Split hands the saved entry on and deletes nothing', (WidgetTester tester) async {
      await pumpOffered(tester);
      await tester.tap(find.text('Split'));
      await tester.settle();
      expect(splits, <Entry>[saved]);
      expect(ledger.entries, <Entry>[saved]);
    });
  });
}
