import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/bloc/saved_notice_bloc.dart';
import 'package:hisaab/split/presentation/bloc/saved_notice_event.dart';
import 'package:hisaab/split/presentation/bloc/saved_notice_state.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_category_repository.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fixtures/habits/chai_habit.dart';
import '../../../helpers/fixtures/ledger/categories.dart';

void main() {
  final Category food = seedCategories.firstWhere((Category c) => c.id == SeedCategoryIds.food);
  final Entry saved = entryAt(900, food, 2400, DateTime(2026, 10, 26, 21, 30));
  const Category chai = Category(id: 40, key: 'own_40', iconKey: 'chai', kind: EntryKind.spent, sort: 8, customName: 'Chai');
  final Entry inChai = entryAt(902, chai, 50, DateTime(2026, 10, 26, 21, 45));
  late FakeLedgerRepository ledger;
  late FakeCategoryRepository categories;
  late FakeHaptics haptics;
  late SavedNoticeBloc bloc;

  setUp(() {
    ledger = FakeLedgerRepository(<Entry>[saved]);
    categories = FakeCategoryRepository(<Category>[...seedCategories, chai]);
    haptics = FakeHaptics();
    bloc = SavedNoticeBloc(deleteEntry: DeleteEntry(ledger: ledger), setHidden: SetCategoryHidden(categories: categories), haptics: haptics);
  });

  tearDown(() async {
    await bloc.close();
    await ledger.dispose();
  });

  group('SavedNoticeBloc (FR-PO-1)', () {
    test('starts idle', () => expect(bloc.state, const SavedNoticeIdle()));

    test('events and states compare by value', () {
      final Entry other = entryAt(901, food, 30, DateTime(2026, 10, 26, 22));
      expect(SavedNoticeOffered(entry: saved, category: food), SavedNoticeOffered(entry: saved, category: food));
      expect(SavedNoticeOffered(entry: saved, category: food), isNot(SavedNoticeOffered(entry: other, category: food)));
      expect(SavedNoticeUndoRequested(saved), SavedNoticeUndoRequested(saved));
      expect(SavedNoticeUndoRequested(saved), isNot(SavedNoticeUndoRequested(other)));
      expect(SavedNoticeOffered(entry: saved, category: food), isNot(SavedNoticeOffered(entry: saved, category: food, made: true)));
      expect(SavedNoticeShown(entry: saved, category: food), isNot(SavedNoticeShown(entry: saved, category: food, made: true)));
      expect(SavedNoticeUndoRequested(saved), isNot(SavedNoticeUndoRequested(saved, made: true)));
      expect(const SavedNoticeUndone(), const SavedNoticeUndone());
      expect(const SavedNoticeUndone(), isNot(const SavedNoticeUndoFailed()));
      expect(const SavedNoticeIdle().props, isEmpty);
    });

    test('a new Spent save is offered with its category', () async {
      await bloc.dispatch(SavedNoticeOffered(entry: saved, category: food));
      expect(bloc.state, SavedNoticeShown(entry: saved, category: food));
    });

    test('Undo deletes the entry with one tick', () async {
      await bloc.dispatch(SavedNoticeOffered(entry: saved, category: food));
      await bloc.dispatch(SavedNoticeUndoRequested(saved));
      expect(ledger.entries, isEmpty);
      expect(bloc.state, const SavedNoticeUndone());
      expect(haptics.events, <String>['tick']);
      expect(categories.categories.where((Category c) => c.hidden), isEmpty);
    });

    test('a save that made its category is offered as made (FR-AD-9 AC-8)', () async {
      await bloc.dispatch(SavedNoticeOffered(entry: inChai, category: chai, made: true));
      expect(bloc.state, SavedNoticeShown(entry: inChai, category: chai, made: true));
    });

    test('Undo of a save that made its category also hides the category (FR-AD-9 AC-8)', () async {
      final Entry added = (await ledger.add(inChai.draft).run()).getOrElse((Failure _) => throw StateError('add failed'));
      await bloc.dispatch(SavedNoticeOffered(entry: added, category: chai, made: true));
      await bloc.dispatch(SavedNoticeUndoRequested(added, made: true));
      expect(ledger.entries, <Entry>[saved]);
      expect(categories.categories.singleWhere((Category c) => c.id == chai.id).hidden, isTrue);
      expect(bloc.state, const SavedNoticeUndone());
      expect(haptics.events, <String>['tick']);
    });

    test('Undo whose hide fails says so with one reject (FR-AD-9 AC-8)', () async {
      categories.failure = DatabaseFailure('locked');
      await bloc.dispatch(SavedNoticeUndoRequested(inChai, made: true));
      categories.failure = null;
      expect(bloc.state, const SavedNoticeUndoFailed());
      expect(haptics.events, <String>['reject']);
    });

    test('a failed Undo keeps the entry and says so with one reject', () async {
      ledger.failure = const EntryNotFoundFailure('gone');
      await bloc.dispatch(SavedNoticeUndoRequested(saved));
      ledger.failure = null;
      expect(ledger.entries, <Entry>[saved]);
      expect(bloc.state, const SavedNoticeUndoFailed());
      expect(haptics.events, <String>['reject']);
    });
  });
}
