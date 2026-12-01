import 'package:hisaab/add_entry/presentation/bloc/add_entry_event.dart';
import 'package:hisaab/add_entry/presentation/bloc/add_entry_state.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/habits/habits.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fixtures/habits/chai_habit.dart';
import '../../../helpers/fixtures/ledger/categories.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  test('tray states compare by their fields', () {
    final EntryForm form = EntryForm(
      kind: EntryKind.spent,
      rupees: 60,
      date: WorkedExample.today,
      today: WorkedExample.today,
      earliestDate: WorkedExample.today,
      tiles: seedCategories,
    );
    expect(AddEntrySaving(form, categoryId: 1).props, <Object?>[form, 1]);
    expect(AddEntryFinished(form, categoryId: 1).props, <Object?>[form, 1]);
    expect(AddEntrySaving(form, categoryId: 1), AddEntrySaving(form, categoryId: 1));
    expect(AddEntryEditing(form, rejections: 2, failed: true).props, <Object?>[form, 2, true]);
  });

  group('your usual (FR-AD-10)', () {
    final EntryForm form = EntryForm(
      kind: EntryKind.spent,
      rupees: 0,
      date: WorkedExample.today,
      today: WorkedExample.today,
      earliestDate: WorkedExample.today,
      tiles: seedCategories,
    );
    final Option<UsualSpend> usual = Option<UsualSpend>.of(UsualSpend(category: chai, amount: Money.fromMajor(20)));
    final Entry entry = entryAt(1, chai, 20, WorkedExample.now);

    test('EntryForm compares by usual and copies it', () {
      expect(form.usual, const Option<UsualSpend>.none());
      expect(form.copyWith(usual: usual), isNot(form));
      expect(form.copyWith(usual: usual).usual, usual);
      expect(form.copyWith(usual: usual).copyWith(rupees: 5).usual, usual);
      expect(form.copyWith(usual: usual).copyWith(usual: const Option<UsualSpend>.none()), form);
    });

    test('AddEntryFinished compares by added', () {
      final AddEntryFinished plain = AddEntryFinished(form, categoryId: 13);
      final AddEntryFinished added = AddEntryFinished(form, categoryId: 13, added: Option<Entry>.of(entry));
      expect(plain.added, const Option<Entry>.none());
      expect(added, isNot(plain));
      expect(added, AddEntryFinished(form, categoryId: 13, added: Option<Entry>.of(entry)));
      expect(added, isNot(AddEntryFinished(form, categoryId: 13, added: Option<Entry>.of(entryAt(2, chai, 20, WorkedExample.now)))));
    });

    test('AddEntryFinished compares by saved and split, and equals the old form when both are None', () {
      final AddEntryFinished plain = AddEntryFinished(form, categoryId: 13);
      expect(plain.props, <Object?>[form, 13]);
      final AddEntryFinished saved = AddEntryFinished(form, categoryId: 13, saved: Option<Entry>.of(entry));
      final AddEntryFinished split = AddEntryFinished(form, split: Option<Entry>.of(entry));
      expect(saved, isNot(plain));
      expect(saved, AddEntryFinished(form, categoryId: 13, saved: Option<Entry>.of(entry)));
      expect(split, isNot(AddEntryFinished(form)));
      expect(split.props, <Object?>[form, null, entry]);
      expect(const AddEntrySplitRequested(), const AddEntrySplitRequested());
    });

    test('AddEntryUsualPicked compares equal', () {
      expect(const AddEntryUsualPicked(), const AddEntryUsualPicked());
      expect(const AddEntryUsualPicked().props, isEmpty);
    });
  });

  group('grid and More (FR-AD-9, D243)', () {
    List<Category> ownCategories(int count) => <Category>[
          for (int i = 0; i < count; i++)
            Category(id: 20 + i, key: 'own_${20 + i}', iconKey: 'tag', kind: EntryKind.spent, sort: 8 + i, customName: 'C$i'),
        ];
    final List<Category> builtIn = seedCategories.where((Category c) => c.kind == EntryKind.spent).toList();
    EntryForm formWith(int own, {EntryKind kind = EntryKind.spent}) => EntryForm(
          kind: kind,
          rupees: 250,
          date: WorkedExample.today,
          today: WorkedExample.today,
          earliestDate: WorkedExample.today,
          tiles: <Category>[...builtIn, ...ownCategories(own)],
        );
    List<int> ids(List<Category> categories) => categories.map((Category c) => c.id).toList();

    test('with 3 own, all are on the grid and More follows them, holding none (D245)', () {
      final EntryForm form = formWith(3);
      expect((form.showsMore, form.canAddMore), (true, false));
      expect(form.gridTiles, form.tiles);
      expect(form.moreTiles, isEmpty);
    });

    test('with 4 own, slot 12 is More: the grid keeps own #1-3 and More holds #4', () {
      final EntryForm form = formWith(4);
      expect(ids(form.gridTiles), <int>[...ids(builtIn), 20, 21, 22]);
      expect(ids(form.moreTiles), <int>[23]);
      expect((form.showsMore, form.canAddMore), (true, true));
    });

    test('with 5 own, the grid keeps own #1-3 and More holds #4 onward, oldest first', () {
      final EntryForm form = formWith(5);
      expect(ids(form.gridTiles), <int>[...ids(builtIn), 20, 21, 22]);
      expect(ids(form.moreTiles), <int>[23, 24]);
      expect((form.showsMore, form.canAddMore), (true, true));
    });

    test('with 12 own, More holds 9 and nothing more can be made', () {
      final EntryForm form = formWith(12);
      expect(form.moreTiles, hasLength(9));
      expect(form.canAddMore, isFalse);
    });

    test('Got never shows More, the link or New', () {
      final EntryForm form = formWith(6, kind: EntryKind.got);
      expect(form.moreTiles, isEmpty);
      expect(form.gridTiles, form.tiles);
      expect((form.showsMore, form.canAddMore), (false, false));
    });
  });
}
