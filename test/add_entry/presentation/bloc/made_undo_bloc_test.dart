import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/add_entry/presentation/bloc/made_undo_bloc.dart';
import 'package:hisaab/add_entry/presentation/bloc/made_undo_event.dart';
import 'package:hisaab/add_entry/presentation/bloc/made_undo_state.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/ledger/ledger.dart';

import '../../../helpers/bloc_dispatch.dart';
import '../../../helpers/fakes/fake_category_repository.dart';
import '../../../helpers/fakes/fake_haptics.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

/// The Undo after a tap on the More sheet made a category (FR-AD-9 AC-8, D226).
void main() {
  const Category chai = Category(id: 40, key: 'own_40', iconKey: 'chai', kind: EntryKind.spent, sort: 8, customName: 'Chai');
  late FakeLedgerRepository ledger;
  late FakeCategoryRepository categories;
  late FakeHaptics haptics;
  late MadeUndoBloc bloc;
  late Entry entry;

  setUp(() {
    entry = Entry(id: 900, amount: WorkedExample.entries.first.amount, kind: EntryKind.spent, categoryId: chai.id, date: WorkedExample.today, createdAt: WorkedExample.now);
    ledger = FakeLedgerRepository(<Entry>[...WorkedExample.entries, entry]);
    categories = FakeCategoryRepository(<Category>[...seedCategories, chai]);
    haptics = FakeHaptics();
    bloc = MadeUndoBloc(deleteEntry: DeleteEntry(ledger: ledger), setHidden: SetCategoryHidden(categories: categories), haptics: haptics);
  });

  tearDown(() async {
    await bloc.close();
    await ledger.dispose();
  });

  test('starts idle', () {
    expect(bloc.state, const MadeUndoIdle());
  });

  test('an offered save is shown', () async {
    await bloc.dispatch(MadeUndoOffered(category: chai, entry: entry));
    expect(bloc.state, MadeUndoShown(category: chai, entry: entry));
  });

  test('Undo deletes the entry and hides the category it made', () async {
    await bloc.dispatch(MadeUndoOffered(category: chai, entry: entry));
    await bloc.dispatch(MadeUndoRequested(category: chai, entry: entry));

    expect(ledger.entries.where((Entry e) => e.id == entry.id), isEmpty);
    expect(categories.categories.singleWhere((Category c) => c.id == chai.id).hidden, isTrue);
    expect(bloc.state, const MadeUndoDone());
    expect(haptics.events, <String>['tick']);
  });

  test('a failed delete keeps the category and the notice state', () async {
    ledger.failure = DatabaseFailure('locked');
    await bloc.dispatch(MadeUndoOffered(category: chai, entry: entry));
    await bloc.dispatch(MadeUndoRequested(category: chai, entry: entry));

    expect(categories.categories.singleWhere((Category c) => c.id == chai.id).hidden, isFalse);
    expect(bloc.state, MadeUndoShown(category: chai, entry: entry));
    expect(haptics.events, isEmpty);
  });

  test('events and states compare by their fields', () {
    final Entry other = Entry(id: 901, amount: entry.amount, kind: EntryKind.spent, categoryId: chai.id, date: WorkedExample.today, createdAt: WorkedExample.now);
    expect(MadeUndoOffered(category: chai, entry: entry), MadeUndoOffered(category: chai, entry: entry));
    expect(MadeUndoOffered(category: chai, entry: entry), isNot(MadeUndoOffered(category: chai, entry: other)));
    expect(MadeUndoRequested(category: chai, entry: entry), isNot(MadeUndoRequested(category: chai, entry: other)));
    expect(MadeUndoShown(category: chai, entry: entry), isNot(MadeUndoShown(category: chai, entry: other)));
    expect(const MadeUndoIdle(), isNot(const MadeUndoDone()));
  });
}
