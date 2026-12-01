import 'package:hisaab/add_entry/domain/more_sheet.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures/ledger/categories.dart';

void main() {
  const Map<String, String> builtInNames = <String, String>{
    'food': 'Food', 'travel': 'Travel', 'shopping': 'Shopping', 'bills': 'Bills',
    'fun': 'Fun', 'health': 'Health', 'home': 'Home', 'other': 'Other',
  };
  String labelOf(Category c) => c.customName ?? builtInNames[c.key]!;
  String wordOf(String key) => key == 'cold_drink' ? 'Cold drink' : '${key[0].toUpperCase()}${key.substring(1)}';

  final List<Category> builtIn = seedCategories.where((Category c) => c.kind == EntryKind.spent).toList();
  Category own(int i, String name, {String icon = 'tag'}) =>
      Category(id: 20 + i, key: 'own_${20 + i}', iconKey: icon, kind: EntryKind.spent, sort: 8 + i, customName: name);
  final List<Category> five = <Category>[own(0, 'Petrol'), own(1, 'Kids'), own(2, 'Pets'), own(3, 'Gym'), own(4, 'Salon')];
  final List<Category> shown = <Category>[...builtIn, ...five];

  MoreSheetContent build(String query, {List<Category>? categories}) {
    final List<Category> all = categories ?? shown;
    final List<Category> owned = all.where((Category c) => c.isOwn).toList();
    return MoreSheet.build(
      query: query,
      shown: all,
      extras: owned.length >= OwnCategories.gridSlots ? owned.skip(OwnCategories.gridSlots - 1).toList() : const <Category>[],
      labelOf: labelOf,
      wordOf: wordOf,
    );
  }

  List<String> wordKeys(MoreSheetContent content) =>
      <String>[for (final (String _, List<MoreWordChoice> words) in content.words) ...words.map((MoreWordChoice w) => w.iconKey)];

  group('MoreSheet.build (FR-AD-9 AC-8, D244)', () {
    test('with no name: Your own holds the extras, then the ready-made words, no results', () {
      final MoreSheetContent content = build('');
      expect(content.yours.map(labelOf), <String>['Gym', 'Salon']);
      expect(wordKeys(content), containsAll(<String>['groceries', 'chai', 'yoga']));
      expect(content.words.first.$1, 'food');
      expect(content.results, isEmpty);
      expect(content.full, isFalse);
    });

    test('a word the user already has as a category is left out of the words', () {
      final List<String> keys = wordKeys(build(''));
      expect(keys, isNot(contains('gym')));
      expect(keys, isNot(contains('kids')));
      expect(keys, isNot(contains('salon')));
      expect(keys, contains('yoga'));
    });

    test('a whitespace-only name is the same as none', () {
      expect(build('   ').results, isEmpty);
    });

    test('"ch" finds Chai and offers to save the typed name', () {
      final List<MoreWell> results = build('ch').results;
      expect(results, contains(const MoreWordChoice('chai', 'Chai')));
      expect(results.last, const MoreSaveTyped('ch'));
    });

    test('"chai" finds Chai only: no save well for a name that already exists', () {
      expect(build('chai').results, <MoreWell>[const MoreWordChoice('chai', 'Chai')]);
    });

    test('"FOOD" finds the built-in Food and nothing new is offered', () {
      expect(build('FOOD').results, <MoreWell>[MoreCategoryChoice(builtIn.first)]);
    });

    test('"cab" points to Travel, saying why, and offers no Cab', () {
      final Category travel = builtIn.firstWhere((Category c) => c.key == 'travel');
      expect(build('cab').results, <MoreWell>[MoreCategoryChoice(travel, via: 'Cab')]);
    });

    test('an own category on the grid is found too', () {
      expect(build('petrol').results, <MoreWell>[MoreCategoryChoice(five.first)]);
    });

    test('a name matching nothing offers only to save it, trimmed', () {
      expect(build('  Chai stall ').results, <MoreWell>[const MoreSaveTyped('Chai stall')]);
    });

    test('at 12 of your own it is full: no words and the name is ignored', () {
      final List<Category> twelve = <Category>[...builtIn, for (int i = 0; i < 12; i++) own(i, 'Own $i')];
      final MoreSheetContent content = build('chai', categories: twelve);
      expect(content.full, isTrue);
      expect(content.words, isEmpty);
      expect(content.results, isEmpty);
      expect(content.yours, hasLength(9));
    });

    test('the same name gives an equal sheet; a different one does not', () {
      expect(build('ch'), build('ch'));
      expect(build('ch'), isNot(build('chai')));
    });
  });
}
