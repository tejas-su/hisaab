import 'dart:async';

import 'package:hisaab/add_entry/presentation/bloc/add_entry_bloc.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_event.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_state.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/core/usecases/use_case.dart';
import 'package:hisaab/habits/habits.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_budget_settings_repository.dart';
import '../../../helpers/fakes/fake_category_repository.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_recurring_repository.dart';
import '../../../helpers/fakes/fake_shares_repository.dart';
import '../../../helpers/fixtures/habits/chai_habit.dart' as habit;
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  late FakeLedgerRepository ledger;
  late FakeHaptics haptics;
  late FakeClock clock;
  late CycleSummary summary;
  late FakeCategoryRepository categoryRepository;

  setUp(() async {
    ledger = FakeLedgerRepository(WorkedExample.entries);
    haptics = FakeHaptics();
    clock = FakeClock(WorkedExample.now);
    categoryRepository = FakeCategoryRepository();
    summary = (await GetCycleSummary(
      ledger: ledger,
      recurring: FakeRecurringRepository(WorkedExample.rules),
      settings: FakeBudgetSettingsRepository(),
      periods: const PeriodCalculator(),
      clock: clock,
    )(const NoParams())
            .run())
        .getOrElse((Failure f) => fail(f.message));
  });

  tearDown(() => ledger.dispose());

  AddEntryBloc build({
    Option<Entry> editing = const Option<Entry>.none(),
    EntryKind kind = EntryKind.spent,
    bool withSummary = true,
    List<Category> categories = seedCategories,
    Option<UsualSpend> usual = const Option<UsualSpend>.none(),
  }) {
    final AddEntryBloc bloc = AddEntryBloc(
      saveEntry: SaveEntry(ledger: ledger, recurring: FakeRecurringRepository(WorkedExample.rules), shares: FakeSharesRepository(ledger: ledger), clock: clock),
      deleteEntry: DeleteEntry(ledger: ledger),
      addOwnCategory: AddOwnCategory(categories: categoryRepository),
      haptics: haptics,
      clock: clock,
      categories: categories,
      summary: withSummary ? Option<CycleSummary>.of(summary) : const Option<CycleSummary>.none(),
      editing: editing,
      kind: kind,
      usual: usual,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  Future<void> type(AddEntryBloc bloc, String digits) async {
    for (final String key in digits.split('')) {
      await bloc.dispatch(AddEntryKeyPressed(key));
    }
  }

  group('AddEntryBloc step 1: amount (FR-AD-1 to FR-AD-4)', () {
    test('opens on Spent with the 8 Spent tiles, today, and no amount', () {
      final EntryForm form = build().state.form;
      expect((form.kind, form.rupees, form.date, form.step), (EntryKind.spent, 0, WorkedExample.today, AddEntryStep.amount));
      expect(form.tiles.map((Category c) => c.key), <String>['food', 'travel', 'shopping', 'bills', 'fun', 'health', 'home', 'other']);
      expect(form.earliestDate, const CalendarDate(2026, 9, 4));
    });

    test('typing shows live digits with one tick each', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '2450');
      expect(bloc.state.form.rupees, 2450);
      expect(haptics.events, List<String>.filled(4, 'tick'));
    });

    test('keys typed faster than the bloc handles them keep their order', () async {
      final AddEntryBloc bloc = build()
        ..add(const AddEntryKeyPressed('2'))
        ..add(const AddEntryKeyPressed('4'))
        ..add(const AddEntryKeyPressed('5'));
      await pumpEventQueue();
      expect(bloc.state.form.rupees, 245);
    });

    test('a 10th digit is rejected with a shake and the reject haptic', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '9999999999');
      expect(bloc.state.form.rupees, 999999999);
      expect((bloc.state as AddEntryEditing).rejections, 1);
      expect(haptics.events.last, 'reject');
    });

    test('quick chips add to the amount (+₹10 then +₹50)', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(const AddEntryQuickAdded(10));
      await bloc.dispatch(const AddEntryQuickAdded(50));
      expect(bloc.state.form.rupees, 60);
    });

    test('a quick chip past the cap is rejected', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '999999999');
      await bloc.dispatch(const AddEntryQuickAdded(10));
      expect((bloc.state as AddEntryEditing).rejections, 1);
    });

    test('backspace and long-press clear', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '245');
      await bloc.dispatch(const AddEntryBackspacePressed());
      expect(bloc.state.form.rupees, 24);
      await bloc.dispatch(const AddEntryCleared());
      expect(bloc.state.form.rupees, 0);
    });

    test('the preview shows what is left today (FR-AD-3)', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '1000');
      expect(bloc.state.form.preview, Option<SpendPreview>.of(FitsToday(Money.fromMajor(430))));
    });

    test('the preview shows the overspend and tomorrow\'s share', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '2450');
      expect(
        bloc.state.form.preview,
        Option<SpendPreview>.of(OverTodayShare(over: Money.fromMajor(1020), tomorrow: Option<Money>.of(Money.fromMajor(1722)))),
      );
    });

    test('no preview for Got, at ₹0, or without a summary', () async {
      final AddEntryBloc got = build(kind: EntryKind.got);
      await type(got, '500');
      expect(got.state.form.preview, const Option<SpendPreview>.none());
      expect(build().state.form.preview, const Option<SpendPreview>.none());
      final AddEntryBloc noSummary = build(withSummary: false);
      await type(noSummary, '5');
      expect(noSummary.state.form.preview, const Option<SpendPreview>.none());
      expect(noSummary.state.form.earliestDate, WorkedExample.today.addDays(-AddEntryBloc.fallbackHistoryDays));
    });

    test('switching to Got shows the Got tiles and drops the preview', () async {
      final AddEntryBloc bloc = build();
      await type(bloc, '500');
      await bloc.dispatch(const AddEntryKindChanged(EntryKind.got));
      expect(bloc.state.form.tiles.map((Category c) => c.key), <String>['salary', 'other_income']);
      expect(bloc.state.form.preview, const Option<SpendPreview>.none());
      expect(bloc.state.form.rupees, 500);
    });

    test('Next needs an amount, then opens step 2 (FR-AD-4)', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(const AddEntryNextPressed());
      expect(bloc.state.form.step, AddEntryStep.amount);
      await bloc.dispatch(const AddEntryKeyPressed('5'));
      await bloc.dispatch(const AddEntryNextPressed());
      expect(bloc.state.form.step, AddEntryStep.category);
    });

    test('Back from step 2 keeps the amount; back on step 1 changes nothing (FR-AD-7)', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(const AddEntryKeyPressed('5'));
      await bloc.dispatch(const AddEntryNextPressed());
      await bloc.dispatch(const AddEntryBackPressed());
      expect((bloc.state.form.step, bloc.state.form.rupees), (AddEntryStep.amount, 5));
      final AddEntryState onStepOne = bloc.state;
      await bloc.dispatch(const AddEntryBackPressed());
      expect(bloc.state, onStepOne);
    });
  });

  group('AddEntryBloc step 2: save (FR-AD-5, FR-AD-6)', () {
    Future<AddEntryBloc> onStepTwo(String digits) async {
      final AddEntryBloc bloc = build();
      await type(bloc, digits);
      await bloc.dispatch(const AddEntryNextPressed());
      return bloc;
    }

    test('tapping a tile saves, flashes that tile, then finishes with the success haptic', () async {
      final AddEntryBloc bloc = await onStepTwo('60');
      await bloc.dispatch(const AddEntryNoteChanged('  Chai  '));
      final Future<void> expectation = expectLater(
        bloc.stream,
        emitsInOrder(<Matcher>[
          isA<AddEntrySaving>().having((AddEntrySaving s) => s.categoryId, 'categoryId', SeedCategoryIds.food),
          isA<AddEntryFinished>(),
        ]),
      );
      await bloc.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      await expectation;
      expect(ledger.saved.single, EntryDraft(amount: Money.fromMajor(60), kind: EntryKind.spent, categoryId: 1, date: WorkedExample.today, note: 'Chai'));
      expect(haptics.events.last, 'success');
    });

    test('a second tap while saving is ignored', () async {
      final AddEntryBloc bloc = await onStepTwo('6');
      bloc
        ..add(const AddEntryCategoryPicked(SeedCategoryIds.food))
        ..add(const AddEntryCategoryPicked(SeedCategoryIds.travel));
      await pumpEventQueue();
      expect(ledger.saved, hasLength(1));
    });

    test('a failed save keeps everything and says so', () async {
      ledger.failure = DatabaseFailure('disk full');
      final AddEntryBloc bloc = await onStepTwo('6');
      await bloc.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      expect(bloc.state, isA<AddEntryEditing>().having((AddEntryEditing s) => s.failed, 'failed', isTrue));
      expect(bloc.state.form.rupees, 6);
      expect(haptics.events.last, 'reject');
    });

    test('the date can be yesterday but never before the earliest date or after today', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(AddEntryDateChanged(WorkedExample.today.addDays(-1)));
      expect(bloc.state.form.date, WorkedExample.today.addDays(-1));
      await bloc.dispatch(const AddEntryDateChanged(CalendarDate(2020, 1, 1)));
      expect(bloc.state.form.date, const CalendarDate(2026, 9, 4));
      await bloc.dispatch(AddEntryDateChanged(WorkedExample.today.addDays(3)));
      expect(bloc.state.form.date, WorkedExample.today);
    });

    test('a back-dated entry has no today preview', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(const AddEntryKeyPressed('6'));
      await bloc.dispatch(AddEntryDateChanged(WorkedExample.today.addDays(-1)));
      expect(bloc.state.form.preview, const Option<SpendPreview>.none());
    });

    test('keys and edits are ignored while saving', () async {
      final AddEntryBloc bloc = await onStepTwo('6');
      bloc
        ..add(const AddEntryCategoryPicked(SeedCategoryIds.food))
        ..add(const AddEntryKeyPressed('1'))
        ..add(const AddEntryNoteChanged('late'));
      await pumpEventQueue();
      expect(bloc.state.form.rupees, 6);
      expect(bloc.state.form.note, '');
    });

    test('closing mid-delete does not throw', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(WorkedExample.entries[3]))..add(const AddEntryDeleteRequested());
      await expectLater(bloc.close(), completes);
    });

    test('closing mid-save does not throw', () async {
      final AddEntryBloc bloc = await onStepTwo('6');
      bloc.add(const AddEntryCategoryPicked(SeedCategoryIds.food));
      await expectLater(bloc.close(), completes);
    });
  });

  group('AddEntryBloc edit mode (FR-AD-8)', () {
    final Entry chai = WorkedExample.entries[3];

    test('opens on step 1 prefilled with the entry', () {
      final EntryForm form = build(editing: Option<Entry>.of(chai)).state.form;
      expect((form.rupees, form.kind, form.note, form.date), (60, EntryKind.spent, 'Chai & samosa', chai.date));
    });

    test('previews only the change in amount', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      await bloc.dispatch(const AddEntryCleared());
      await type(bloc, '160');
      expect(bloc.state.form.preview, Option<SpendPreview>.of(FitsToday(Money.fromMajor(1330))));
    });

    test('editing a bill posted today shows no today preview, since it sits in the pool (D119)', () async {
      final Entry rentToday = Entry(
        id: 50,
        amount: Money.fromMajor(15000),
        kind: EntryKind.spent,
        categoryId: SeedCategoryIds.home,
        date: WorkedExample.today,
        createdAt: WorkedExample.now,
        recurringId: WorkedExample.rent.id,
      );
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(rentToday));
      await bloc.dispatch(const AddEntryCleared());
      await type(bloc, '14000');
      expect(bloc.state.form.preview, const Option<SpendPreview>.none());
    });

    test('saving replaces the entry', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      await bloc.dispatch(const AddEntryKeyPressed('0'));
      await bloc.dispatch(const AddEntryNextPressed());
      await bloc.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      expect(ledger.entries.firstWhere((Entry e) => e.id == chai.id).amount, Money.fromMajor(600));
    });

    test('Delete removes it and closes', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      await bloc.dispatch(const AddEntryDeleteRequested());
      expect(bloc.state, isA<AddEntryFinished>());
      expect(ledger.entries, isNot(contains(chai)));
    });

    test('a second Delete tap while deleting is dropped', () async {
      final Completer<void> slowDelete = Completer<void>();
      ledger.nextDeleteGate = slowDelete;
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai))..add(const AddEntryDeleteRequested());
      await pumpEventQueue();
      bloc.add(const AddEntryDeleteRequested());
      await pumpEventQueue();
      slowDelete.complete();
      await pumpEventQueue();
      expect(bloc.state, isA<AddEntryFinished>());
      expect(haptics.events, <String>['success']);
    });

    test('a failed delete keeps the tray open', () async {
      ledger.failure = DatabaseFailure('locked');
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      await bloc.dispatch(const AddEntryDeleteRequested());
      expect(bloc.state, isA<AddEntryEditing>().having((AddEntryEditing s) => s.failed, 'failed', isTrue));
    });

    test('Delete does nothing when adding', () async {
      final AddEntryBloc bloc = build();
      await bloc.dispatch(const AddEntryDeleteRequested());
      expect(bloc.state, isA<AddEntryEditing>());
    });
  });

  test('events compare by their fields', () {
    expect(const AddEntryKindChanged(EntryKind.got).props, <Object?>[EntryKind.got]);
    expect(const AddEntryKeyPressed('5').props, <Object?>['5']);
    expect(const AddEntryQuickAdded(10).props, <Object?>[10]);
    expect(const AddEntryDateChanged(CalendarDate(2026, 10, 1)).props, <Object?>[const CalendarDate(2026, 10, 1)]);
    expect(const AddEntryNoteChanged('Chai').props, <Object?>['Chai']);
    expect(const AddEntryCategoryPicked(1).props, <Object?>[1]);
    expect(const AddEntryNextPressed().props, isEmpty);
  });

  group('AddEntryBloc new category (FR-AD-9, D138)', () {
    const Category petrol = Category(id: 13, key: 'own_13', iconKey: 'fuel', kind: EntryKind.spent, sort: 8, customName: 'Petrol');
    const Category gym = Category(id: 14, key: 'own_14', iconKey: 'gym', kind: EntryKind.spent, sort: 9, customName: 'Gym', hidden: true);
    final Map<int, String> labels = <int, String>{SeedCategoryIds.food: 'Food'};

    Future<AddEntryBloc> onMoreSheet() async {
      final AddEntryBloc bloc = build();
      await type(bloc, '250');
      await bloc.dispatch(const AddEntryNextPressed());
      await bloc.dispatch(const AddEntryMoreOpened());
      return bloc;
    }

    test('the user\'s own tiles follow the 8 in order; hidden ones leave the tray', () {
      final EntryForm form = build(categories: <Category>[...seedCategories, gym, petrol]).state.form;
      expect(form.tiles.map((Category c) => c.key).skip(8), <String>['own_13']);
      expect(form.showsMore, isTrue);
    });

    List<Category> ownCategories(int count, {int hiddenIndex = -1}) => <Category>[
          for (int i = 0; i < count; i++)
            Category(id: 20 + i, key: 'own_${20 + i}', iconKey: 'tag', kind: EntryKind.spent, sort: 8 + i, customName: 'C$i', hidden: i == hiddenIndex),
        ];

    test('More opens the More step, and Back returns to the grid with the amount kept (D225)', () async {
      final AddEntryBloc bloc = build(categories: <Category>[...seedCategories, ...ownCategories(5)]);
      await type(bloc, '250');
      await bloc.dispatch(const AddEntryNextPressed());

      await bloc.dispatch(const AddEntryMoreOpened());
      expect(bloc.state.form.step, AddEntryStep.more);

      await bloc.dispatch(const AddEntryBackPressed());
      expect((bloc.state.form.step, bloc.state.form.rupees), (AddEntryStep.category, 250));
    });

    test('hiding one of 4 own leaves 3: all on the grid, and More holds none of them (D225, D227)', () {
      final EntryForm form = build(categories: <Category>[...seedCategories, ...ownCategories(4, hiddenIndex: 1)]).state.form;
      expect(form.moreTiles, isEmpty);
      expect(form.gridTiles.map((Category c) => c.id).skip(8), <int>[20, 22, 23]);
      expect(form.showsMore, isTrue);
    });

    test('editing an entry, More is offered and an extra takes the entry (FR-AD-8, D225)', () async {
      final Entry entry = ledger.entries.firstWhere((Entry e) => e.kind == EntryKind.spent && e.recurringId == null);
      final AddEntryBloc bloc = build(categories: <Category>[...seedCategories, ...ownCategories(5)], editing: Option<Entry>.of(entry));
      expect(bloc.state.form.moreTiles.map((Category c) => c.id), <int>[23, 24]);

      await bloc.dispatch(const AddEntryMoreOpened());
      await bloc.dispatch(const AddEntryCategoryPicked(24));

      expect(ledger.saved.last.categoryId, 24);
    });

    group('ready-made words on the More sheet (FR-AD-9 AC-8, D226)', () {
      final Map<int, String> labels = <int, String>{SeedCategoryIds.food: 'Food'};

      Future<AddEntryBloc> onMore({List<Category>? categories}) async {
        final List<Category> all = categories ?? <Category>[...seedCategories, ...ownCategories(4)];
        categoryRepository = FakeCategoryRepository(all);
        final AddEntryBloc bloc = AddEntryBloc(
          saveEntry: SaveEntry(ledger: ledger, recurring: FakeRecurringRepository(WorkedExample.rules), shares: FakeSharesRepository(ledger: ledger), clock: clock),
          deleteEntry: DeleteEntry(ledger: ledger),
          addOwnCategory: AddOwnCategory(categories: categoryRepository),
          haptics: haptics,
          clock: clock,
          categories: all,
          summary: Option<CycleSummary>.of(summary),
        );
        addTearDown(bloc.close);
        await type(bloc, '250');
        await bloc.dispatch(const AddEntryNextPressed());
        await bloc.dispatch(const AddEntryMoreOpened());
        return bloc;
      }

      test('a word tap makes the category and saves the entry in it, reporting what it made', () async {
        final AddEntryBloc bloc = await onMore();
        await bloc.dispatch(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));

        final Category chai = categoryRepository.categories.singleWhere((Category c) => c.customName == 'Chai');
        expect(chai.iconKey, 'chai');
        expect(ledger.saved.last.categoryId, chai.id);
        final AddEntryState state = bloc.state;
        expect(state, isA<AddEntryFinished>());
        expect((state as AddEntryFinished).made.map(((Category, Entry) m) => m.$1.id), Option<int>.of(chai.id));
      });

      test('a word that is a hidden category of the user\'s own brings it back, no copy, and reports it', () async {
        const Category hiddenChai = Category(id: 40, key: 'own_40', iconKey: 'chai', kind: EntryKind.spent, sort: 30, customName: 'Chai', hidden: true);
        final AddEntryBloc bloc = await onMore(categories: <Category>[...seedCategories, ...ownCategories(4), hiddenChai]);
        await bloc.dispatch(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));

        expect(categoryRepository.categories.where((Category c) => c.customName == 'Chai'), hasLength(1));
        expect(categoryRepository.categories.singleWhere((Category c) => c.id == 40).hidden, isFalse);
        expect((bloc.state as AddEntryFinished).made.map(((Category, Entry) m) => m.$1.id), const Option<int>.of(40));
      });

      test('a typed name saved from More also reports the category it made', () async {
        final AddEntryBloc bloc = await onMore();
        await bloc.dispatch(const AddEntryNewCategoryNameChanged('Chai stall'));
        await bloc.dispatch(AddEntryNewCategorySaved(labels));
        expect((bloc.state as AddEntryFinished).made.isSome(), isTrue);
      });

      test('editing an entry, a word tap moves it but reports nothing made, so no Undo can delete it', () async {
        final Entry entry = ledger.entries.firstWhere((Entry e) => e.kind == EntryKind.spent && e.recurringId == null);
        final List<Category> all = <Category>[...seedCategories, ...ownCategories(4)];
        categoryRepository = FakeCategoryRepository(all);
        final AddEntryBloc bloc = AddEntryBloc(
          saveEntry: SaveEntry(ledger: ledger, recurring: FakeRecurringRepository(WorkedExample.rules), shares: FakeSharesRepository(ledger: ledger), clock: clock),
          deleteEntry: DeleteEntry(ledger: ledger),
          addOwnCategory: AddOwnCategory(categories: categoryRepository),
          haptics: haptics,
          clock: clock,
          categories: all,
          summary: Option<CycleSummary>.of(summary),
          editing: Option<Entry>.of(entry),
        );
        addTearDown(bloc.close);
        await bloc.dispatch(const AddEntryMoreOpened());
        await bloc.dispatch(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));

        final Category chai = categoryRepository.categories.singleWhere((Category c) => c.customName == 'Chai');
        expect(ledger.entries.singleWhere((Entry e) => e.id == entry.id).categoryId, chai.id);
        expect((bloc.state as AddEntryFinished).made, const Option<(Category, Entry)>.none());
      });

      test('a tap on a category the user already has reports nothing made', () async {
        final AddEntryBloc bloc = await onMore();
        await bloc.dispatch(const AddEntryCategoryPicked(23));
        expect((bloc.state as AddEntryFinished).made, const Option<(Category, Entry)>.none());
      });

      test('a typed name that is already shown reports nothing made', () async {
        final AddEntryBloc bloc = await onMore();
        await bloc.dispatch(const AddEntryNewCategoryNameChanged('food'));
        await bloc.dispatch(AddEntryNewCategorySaved(labels));
        expect((bloc.state as AddEntryFinished).made, const Option<(Category, Entry)>.none());
      });

      test('the icon step opened from More returns to More on a pick and on Back', () async {
        final AddEntryBloc bloc = await onMore();
        await bloc.dispatch(const AddEntryNewCategoryNameChanged('Chai stall'));
        await bloc.dispatch(const AddEntryIconStepOpened());
        await bloc.dispatch(const AddEntryIconPicked('coffee'));
        expect((bloc.state.form.step, bloc.state.form.draftIconKey), (AddEntryStep.more, 'coffee'));

        await bloc.dispatch(const AddEntryIconStepOpened());
        await bloc.dispatch(const AddEntryBackPressed());
        expect(bloc.state.form.step, AddEntryStep.more);
      });

      test('a second word tap while the first save is gated writes once', () async {
        final AddEntryBloc bloc = await onMore();
        final Completer<void> slowSave = Completer<void>();
        ledger.nextAddGate = slowSave;
        bloc.add(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));
        await pumpEventQueue();
        bloc.add(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));
        await pumpEventQueue();
        slowSave.complete();
        await pumpEventQueue();
        expect(ledger.saved, hasLength(1));
      });

      test('AddEntryReadyMadePicked compares by its fields', () {
        expect(AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels), AddEntryReadyMadePicked(iconKey: 'chai', word: 'Chai', labels: labels));
      });
    });

    test('AddEntryMoreOpened compares equal', () {
      expect(const AddEntryMoreOpened(), const AddEntryMoreOpened());
    });

    test('Got never offers a new category', () {
      expect(build(kind: EntryKind.got).state.form.showsMore, isFalse);
    });

    test('More opens with nothing typed and the icon following the name', () async {
      final EntryForm form = (await onMoreSheet()).state.form;
      expect((form.step, form.draftName, form.draftIcon), (AddEntryStep.more, '', const Option<String>.none()));
      expect(form.draftIconKey, CategoryIcon.fallback);
    });

    test('typing a name picks its icon', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol'));
      expect((bloc.state.form.draftName, bloc.state.form.draftIconKey), ('Petrol', 'fuel'));
    });

    test('a picked icon stays when the name changes, and back on the More sheet', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol'));
      await bloc.dispatch(const AddEntryIconStepOpened());
      expect(bloc.state.form.step, AddEntryStep.newIcon);

      await bloc.dispatch(const AddEntryIconPicked('car'));
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol pump'));

      expect((bloc.state.form.step, bloc.state.form.draftIconKey), (AddEntryStep.more, 'car'));
    });

    test('picking the name\'s own icon goes back to following the name', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol'));
      await bloc.dispatch(const AddEntryIconPicked('fuel'));
      expect(bloc.state.form.draftIcon, const Option<String>.none());
    });

    test('back goes icon step → More → grid, keeping what was typed and the amount', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol'));
      await bloc.dispatch(const AddEntryIconStepOpened());

      await bloc.dispatch(const AddEntryBackPressed());
      expect(bloc.state.form.step, AddEntryStep.more);
      await bloc.dispatch(const AddEntryBackPressed());
      expect((bloc.state.form.step, bloc.state.form.draftName, bloc.state.form.rupees), (AddEntryStep.category, 'Petrol', 250));
    });

    test('Save in Petrol makes the category and saves the entry in it, then finishes', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged(' Petrol '));

      await bloc.dispatch(AddEntryNewCategorySaved(labels));

      final Category made = categoryRepository.categories.singleWhere((Category c) => c.isOwn);
      expect((made.customName, made.iconKey), ('Petrol', 'fuel'));
      expect(ledger.saved.single.categoryId, made.id);
      expect(ledger.saved.single.amount, Money.fromMajor(250));
      expect(bloc.state, isA<AddEntryFinished>());
      expect(haptics.events.last, 'success');
    });

    test('a name that matches a built-in category saves there and makes nothing', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('food'));

      await bloc.dispatch(AddEntryNewCategorySaved(labels));

      expect(categoryRepository.categories.where((Category c) => c.isOwn), isEmpty);
      expect(ledger.saved.single.categoryId, SeedCategoryIds.food);
    });

    test('an empty name saves nothing', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('   '));

      await bloc.dispatch(AddEntryNewCategorySaved(labels));

      expect(ledger.saved, isEmpty);
      expect(bloc.state, isA<AddEntryEditing>());
    });

    test('a refused category keeps the More sheet open with "Couldn\'t save" and nothing lost', () async {
      final AddEntryBloc bloc = await onMoreSheet();
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Petrol'));
      categoryRepository.failure = DatabaseFailure('locked');

      await bloc.dispatch(AddEntryNewCategorySaved(labels));

      final AddEntryState state = bloc.state;
      expect(state, isA<AddEntryEditing>().having((AddEntryEditing s) => s.failed, 'failed', isTrue));
      expect((state.form.step, state.form.draftName), (AddEntryStep.more, 'Petrol'));
      expect(ledger.saved, isEmpty);
    });
  });

  group('AddEntryBloc your usual (FR-AD-10, D153)', () {
    final List<Category> withChai = <Category>[...seedCategories, habit.chai];
    final UsualSpend chaiTwenty = UsualSpend(category: habit.chai, amount: Money.fromMajor(20));
    final Option<UsualSpend> some = Option<UsualSpend>.of(chaiTwenty);
    const Option<UsualSpend> none = Option<UsualSpend>.none();

    AddEntryBloc withUsual({Option<UsualSpend>? usual}) => build(categories: withChai, usual: usual ?? some);

    test('a new Spent tray opens with the usual it was given (AC-1)', () {
      final EntryForm form = withUsual().state.form;
      expect((form.usual, form.rupees, form.date), (some, 0, WorkedExample.today));
    });

    test('edit mode drops it (AC-1)', () {
      final AddEntryBloc bloc = build(categories: withChai, usual: some, editing: Option<Entry>.of(WorkedExample.entries[3]));
      expect(bloc.state.form.usual, none);
    });

    test('a tray opened on Got drops it (AC-1)', () {
      expect(build(categories: withChai, usual: some, kind: EntryKind.got).state.form.usual, none);
    });

    test('no event adds a usual (AC-1 "never appears late")', () async {
      final AddEntryBloc bloc = build(categories: withChai);
      final List<AddEntryEvent> events = <AddEntryEvent>[
        const AddEntryKeyPressed('5'),
        const AddEntryQuickAdded(10),
        const AddEntryBackspacePressed(),
        const AddEntryCleared(),
        const AddEntryKindChanged(EntryKind.got),
        const AddEntryKindChanged(EntryKind.spent),
        const AddEntryKeyPressed('7'),
        const AddEntryNextPressed(),
        const AddEntryBackPressed(),
        AddEntryDateChanged(WorkedExample.today.addDays(-1)),
        const AddEntryNoteChanged('x'),
        const AddEntryUsualPicked(),
      ];
      final List<Option<UsualSpend>> seen = <Option<UsualSpend>>[];
      final StreamSubscription<AddEntryState> states = bloc.stream.listen((AddEntryState s) => seen.add(s.form.usual));
      addTearDown(states.cancel);
      events.forEach(bloc.add);
      await pumpEventQueue();
      expect(seen, isNotEmpty);
      expect(seen, everyElement(none));
      expect(ledger.saved, isEmpty);
    });

    final List<(String, AddEntryEvent)> inputs = <(String, AddEntryEvent)>[
      ('a digit', const AddEntryKeyPressed('5')),
      ('a quick chip', const AddEntryQuickAdded(10)),
      ('⌫', const AddEntryBackspacePressed()),
      ('a long-press clear', const AddEntryCleared()),
      ('switching to Got', const AddEntryKindChanged(EntryKind.got)),
    ];
    for (final (String name, AddEntryEvent event) in inputs) {
      test('$name hides it (AC-3)', () async {
        final AddEntryBloc bloc = withUsual();
        await bloc.dispatch(event);
        expect(bloc.state.form.usual, none);
      });
    }

    test('a leading zero hides it though the amount stays ₹0 (AC-3)', () async {
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryKeyPressed('0'));
      expect((bloc.state.form.usual, bloc.state.form.rupees), (none, 0));
    });

    test('a refused chip hides it too (AC-3 "any input")', () async {
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryQuickAdded(1000000000));
      expect((bloc.state as AddEntryEditing).rejections, 1);
      expect(bloc.state.form.usual, none);
    });

    test('switching back to Spent does not bring it back (AC-3)', () async {
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryKindChanged(EntryKind.got));
      await bloc.dispatch(const AddEntryKindChanged(EntryKind.spent));
      expect(bloc.state.form.usual, none);
    });

    test('clearing the amount to ₹0 does not bring it back (AC-3)', () async {
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryKeyPressed('5'));
      await bloc.dispatch(const AddEntryCleared());
      expect((bloc.state.form.usual, bloc.state.form.rupees), (none, 0));
    });

    test('a pill tap saves that amount in that category, today, with no note (AC-4, BR-17)', () async {
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(
        ledger.saved.single,
        EntryDraft(amount: Money.fromMajor(20), kind: EntryKind.spent, categoryId: habit.chai.id, date: WorkedExample.today),
      );
    });

    test('it emits Saving with the category, then Finished carrying the saved entry, with the success haptic (AC-4)', () async {
      final AddEntryBloc bloc = withUsual();
      final Future<void> expectation = expectLater(
        bloc.stream,
        emitsInOrder(<Matcher>[
          isA<AddEntrySaving>()
              .having((AddEntrySaving s) => s.categoryId, 'categoryId', habit.chai.id)
              .having((AddEntrySaving s) => s.form.usual, 'usual', some),
          isA<AddEntryFinished>().having((AddEntryFinished s) => s.categoryId, 'categoryId', habit.chai.id),
        ]),
      );
      await bloc.dispatch(const AddEntryUsualPicked());
      await expectation;
      expect((bloc.state as AddEntryFinished).added, Option<Entry>.of(ledger.entries.last));
      expect(ledger.entries.last.categoryId, habit.chai.id);
      expect(haptics.events, <String>['success']);
    });

    test("the saved amount is the suggestion's, to the paise, at the 9-digit cap too (BR-17, BR-10)", () async {
      const Money odd = Money(2050);
      final AddEntryBloc bloc = withUsual(usual: Option<UsualSpend>.of(UsualSpend(category: habit.chai, amount: odd)));
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(ledger.saved.single.amount, odd);

      final Money cap = Money.fromMajor(999999999);
      final AddEntryBloc atCap = withUsual(usual: Option<UsualSpend>.of(UsualSpend(category: habit.chai, amount: cap)));
      await atCap.dispatch(const AddEntryUsualPicked());
      expect(ledger.saved.last.amount, cap);
    });

    test('a second tap while the first save is gated writes once (AC-4)', () async {
      final Completer<void> slowSave = Completer<void>();
      ledger.nextAddGate = slowSave;
      final AddEntryBloc bloc = withUsual()..add(const AddEntryUsualPicked());
      await pumpEventQueue();
      bloc.add(const AddEntryUsualPicked());
      await pumpEventQueue();
      expect(bloc.state, isA<AddEntrySaving>());
      slowSave.complete();
      await pumpEventQueue();
      expect(bloc.state, isA<AddEntryFinished>());
      expect(ledger.saved, hasLength(1));
      expect(haptics.events, <String>['success']);
    });

    test('a failed save keeps the tray open, says so and keeps the pill (AC-4)', () async {
      ledger.failure = DatabaseFailure('disk full');
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(bloc.state, isA<AddEntryEditing>().having((AddEntryEditing s) => s.failed, 'failed', isTrue));
      expect((bloc.state.form.usual, bloc.state.form.step), (some, AddEntryStep.amount));
      expect(haptics.events.last, 'reject');
    });

    test('a tap after a failed save tries again (AC-4)', () async {
      ledger.failure = DatabaseFailure('disk full');
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryUsualPicked());
      ledger.failure = null;
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(bloc.state, isA<AddEntryFinished>());
      expect(ledger.saved.single.amount, Money.fromMajor(20));
    });

    test('a digit after a failed save clears the message and the pill', () async {
      ledger.failure = DatabaseFailure('disk full');
      final AddEntryBloc bloc = withUsual();
      await bloc.dispatch(const AddEntryUsualPicked());
      await bloc.dispatch(const AddEntryKeyPressed('5'));
      expect(bloc.state, isA<AddEntryEditing>().having((AddEntryEditing s) => s.failed, 'failed', isFalse));
      expect(bloc.state.form.usual, none);
    });

    test('a pill tap with no usual does nothing', () async {
      final AddEntryBloc bloc = build(categories: withChai);
      final AddEntryState before = bloc.state;
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(bloc.state, before);
      expect(ledger.saved, isEmpty);
      expect(haptics.events, isEmpty);
    });

    test('a pill tap while saving does nothing', () async {
      final Completer<void> slowSave = Completer<void>();
      ledger.nextAddGate = slowSave;
      final AddEntryBloc bloc = withUsual();
      await type(bloc, '6');
      await bloc.dispatch(const AddEntryNextPressed());
      bloc.add(const AddEntryCategoryPicked(SeedCategoryIds.food));
      await pumpEventQueue();
      await bloc.dispatch(const AddEntryUsualPicked());
      expect(bloc.state, isA<AddEntrySaving>());
      slowSave.complete();
      await pumpEventQueue();
      expect(ledger.saved.single.categoryId, SeedCategoryIds.food);
    });

    test('a normal tile save finishes with no added entry (BR-10 "Save has no Undo")', () async {
      final AddEntryBloc bloc = withUsual();
      await type(bloc, '6');
      await bloc.dispatch(const AddEntryNextPressed());
      await bloc.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      expect(bloc.state, isA<AddEntryFinished>().having((AddEntryFinished s) => s.added, 'added', const Option<Entry>.none()));
    });

    test('closing mid-save does not throw', () async {
      final AddEntryBloc bloc = withUsual()..add(const AddEntryUsualPicked());
      await expectLater(bloc.close(), completes);
    });
  });

  group('AddEntryBloc split (FR-PO-1, FR-PO-2)', () {
    final Entry chai = WorkedExample.entries[3];
    final Entry splitChai = chai.withShares(<EntryShare>[EntryShare(personId: 1, amount: Money.fromMajor(40))]);

    Future<AddEntryBloc> onTiles(String digits, {EntryKind kind = EntryKind.spent}) async {
      final AddEntryBloc bloc = build(kind: kind);
      await type(bloc, digits);
      await bloc.dispatch(const AddEntryNextPressed());
      return bloc;
    }

    test('a tile save of a new Spent entry finishes with saved: the entry', () async {
      final AddEntryBloc bloc = await onTiles('60');
      await bloc.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      expect((bloc.state as AddEntryFinished).saved, Option<Entry>.of(ledger.entries.last));
      expect((bloc.state as AddEntryFinished).split, const Option<Entry>.none());
    });

    test('a Got save, an edit save and a delete finish with saved: None', () async {
      final AddEntryBloc got = await onTiles('500', kind: EntryKind.got);
      await got.dispatch(AddEntryCategoryPicked(got.state.form.tiles.first.id));
      expect((got.state as AddEntryFinished).saved, const Option<Entry>.none());

      final AddEntryBloc edit = build(editing: Option<Entry>.of(chai));
      await edit.dispatch(const AddEntryNextPressed());
      await edit.dispatch(const AddEntryCategoryPicked(SeedCategoryIds.food));
      expect((edit.state as AddEntryFinished).saved, const Option<Entry>.none());

      final AddEntryBloc deleted = build(editing: Option<Entry>.of(chai));
      await deleted.dispatch(const AddEntryDeleteRequested());
      expect((deleted.state as AddEntryFinished).saved, const Option<Entry>.none());
    });

    test('Save in {name} on the More sheet of a new Spent entry finishes with saved too', () async {
      final AddEntryBloc bloc = await onTiles('60');
      await bloc.dispatch(const AddEntryMoreOpened());
      await bloc.dispatch(const AddEntryNewCategoryNameChanged('Gym'));
      await bloc.dispatch(const AddEntryNewCategorySaved(<int, String>{}));
      expect((bloc.state as AddEntryFinished).saved, Option<Entry>.of(ledger.entries.last));
    });

    test('canSplit holds for a saved entry and drops once the amount, kind, date or note changes', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      expect(bloc.state.form.canSplit, isTrue);
      await bloc.dispatch(const AddEntryKeyPressed('0'));
      expect(bloc.state.form.canSplit, isFalse);
      await bloc.dispatch(const AddEntryBackspacePressed());
      expect(bloc.state.form.canSplit, isTrue);
      await bloc.dispatch(const AddEntryNoteChanged('x'));
      expect(bloc.state.form.canSplit, isFalse);
      await bloc.dispatch(AddEntryNoteChanged(chai.note!));
      await bloc.dispatch(AddEntryDateChanged(chai.date.addDays(-1)));
      expect(bloc.state.form.canSplit, isFalse);
      await bloc.dispatch(AddEntryDateChanged(chai.date));
      await bloc.dispatch(const AddEntryKindChanged(EntryKind.got));
      expect(bloc.state.form.canSplit, isFalse);
    });

    test('canSplit is false when adding, and for a bill the app posted', () {
      expect(build().state.form.canSplit, isFalse);
      final Entry bill = Entry(
        id: 50,
        amount: Money.fromMajor(15000),
        kind: EntryKind.spent,
        categoryId: SeedCategoryIds.home,
        date: WorkedExample.today,
        createdAt: WorkedExample.now,
        recurringId: WorkedExample.rent.id,
      );
      expect(build(editing: Option<Entry>.of(bill)).state.form.canSplit, isFalse);
    });

    test('a split entry opens at what was paid, and canSplit holds', () {
      final EntryForm form = build(editing: Option<Entry>.of(splitChai)).state.form;
      expect((form.rupees, form.canSplit), (60, true));
    });

    test('the preview of a split entry being edited counts only the change in what was paid', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(splitChai));
      await bloc.dispatch(const AddEntryCleared());
      await type(bloc, '160');
      expect(bloc.state.form.preview, Option<SpendPreview>.of(FitsToday(Money.fromMajor(1330))));
    });

    test('AddEntrySplitRequested finishes with split: the edited entry and saves nothing', () async {
      final AddEntryBloc bloc = build(editing: Option<Entry>.of(chai));
      await bloc.dispatch(const AddEntrySplitRequested());
      expect(bloc.state, isA<AddEntryFinished>().having((AddEntryFinished s) => s.split, 'split', Option<Entry>.of(chai)));
      expect((bloc.state as AddEntryFinished).saved, const Option<Entry>.none());
      expect(ledger.saved, isEmpty);
    });

    test('AddEntrySplitRequested does nothing when adding or once the amount changed', () async {
      final AddEntryBloc adding = build();
      await adding.dispatch(const AddEntrySplitRequested());
      expect(adding.state, isA<AddEntryEditing>());
      final AddEntryBloc changed = build(editing: Option<Entry>.of(chai));
      await changed.dispatch(const AddEntryKeyPressed('0'));
      await changed.dispatch(const AddEntrySplitRequested());
      expect(changed.state, isA<AddEntryEditing>());
    });
  });
}
