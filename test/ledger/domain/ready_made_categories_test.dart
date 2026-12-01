import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/ledger/presentation/category_icon_groups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReadyMadeCategories (D244)', () {
    final List<String> words = <String>[for (final (String _, List<String> keys) in ReadyMadeCategories.groups) ...keys];

    test('offers words with no built-in home, Groceries included', () {
      expect(words, containsAll(<String>['groceries', 'chai', 'gym', 'kids', 'cigarettes']));
    });

    test('leaves out words that overlap a built-in, and the plain tag', () {
      expect(words, isNot(contains('cab')));
      expect(words, isNot(contains('eating_out')));
      expect(words, isNot(contains('medicine')));
      expect(words, isNot(contains('tag')));
    });

    test('every overlap is a curated icon pointing at a built-in Spent category', () {
      expect(CategoryIcon.keys, containsAll(ReadyMadeCategories.overlaps.keys));
      expect(
        ReadyMadeCategories.overlaps.values.toSet(),
        everyElement(isIn(<String>['food', 'travel', 'shopping', 'bills', 'fun', 'health', 'home'])),
      );
    });

    test('keeps the icon sheet\'s groups and order', () {
      final List<(String, List<String>)> expected = <(String, List<String>)>[
        for (final (String group, List<String> keys) in CategoryIconGroups.all)
          (group, keys.where((String key) => key != 'tag' && !ReadyMadeCategories.overlaps.containsKey(key)).toList()),
      ].where(((String, List<String>) g) => g.$2.isNotEmpty).toList();
      List<List<String>> flat(List<(String, List<String>)> groups) =>
          <List<String>>[for (final (String group, List<String> keys) in groups) <String>[group, ...keys]];
      expect(flat(ReadyMadeCategories.groups), flat(expected));
    });
  });
}
