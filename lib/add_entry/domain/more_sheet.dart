import 'package:equatable/equatable.dart';

import '../../ledger/ledger.dart';

/// One well the *More* sheet can show (FR-AD-9 AC-8, D244).
sealed class MoreWell extends Equatable {
  const MoreWell();
}

/// A category the user already has, built-in or their own. [via] is the typed word that
/// belongs to it, for the "Cab is in Travel" line.
final class MoreCategoryChoice extends MoreWell {
  const MoreCategoryChoice(this.category, {this.via});

  final Category category;
  final String? via;

  @override
  List<Object?> get props => <Object?>[category, via];
}

/// A ready-made word with icon [iconKey]; a tap makes the category [word] on first use.
final class MoreWordChoice extends MoreWell {
  const MoreWordChoice(this.iconKey, this.word);

  final String iconKey;
  final String word;

  @override
  List<Object?> get props => <Object?>[iconKey, word];
}

/// Saves under the typed [name], which matches no category or word.
final class MoreSaveTyped extends MoreWell {
  const MoreSaveTyped(this.name);

  final String name;

  @override
  List<Object?> get props => <Object?>[name];
}

/// What the *More* sheet shows: with no name, [yours] then the [words] by group; with a name,
/// only the [results]. [full] means the user has the most of their own, so no words show.
final class MoreSheetContent extends Equatable {
  const MoreSheetContent({required this.full, required this.yours, required this.words, required this.results});

  final bool full;
  final List<Category> yours;
  final List<(String, List<MoreWordChoice>)> words;
  final List<MoreWell> results;

  // why: a record compares its list by identity; spreading the groups compares them by value.
  @override
  List<Object?> get props => <Object?>[full, yours, for (final (String group, List<MoreWordChoice> list) in words) ...<Object?>[group, list], results];
}

/// Works out the *More* sheet for a typed name (FR-AD-9 AC-8, D244).
abstract final class MoreSheet {
  /// Builds the sheet from the [shown] *Spent* categories, the [extras] behind *More*, and the
  /// typed [query]. [labelOf] and [wordOf] give the localised names.
  static MoreSheetContent build({
    required String query,
    required List<Category> shown,
    required List<Category> extras,
    required String Function(Category) labelOf,
    required String Function(String iconKey) wordOf,
  }) {
    final bool full = shown.where((Category c) => c.isOwn).length >= OwnCategories.max;
    final Set<String> taken = <String>{for (final Category c in shown) labelOf(c).toLowerCase()};
    final List<(String, List<MoreWordChoice>)> words = full
        ? const <(String, List<MoreWordChoice>)>[]
        : <(String, List<MoreWordChoice>)>[
            for (final (String group, List<String> keys) in ReadyMadeCategories.groups)
              (group, <MoreWordChoice>[for (final String key in keys) if (!taken.contains(wordOf(key).toLowerCase())) MoreWordChoice(key, wordOf(key))]),
          ].where(((String, List<MoreWordChoice>) group) => group.$2.isNotEmpty).toList();
    final String name = query.trim();
    return MoreSheetContent(
      full: full,
      yours: extras,
      words: words,
      results: full || name.isEmpty ? const <MoreWell>[] : _results(name, shown, words, taken, labelOf, wordOf),
    );
  }

  static List<MoreWell> _results(
    String name,
    List<Category> shown,
    List<(String, List<MoreWordChoice>)> words,
    Set<String> taken,
    String Function(Category) labelOf,
    String Function(String iconKey) wordOf,
  ) {
    final String needle = name.toLowerCase();
    final List<Category> found = shown.where((Category c) => labelOf(c).toLowerCase().contains(needle)).toList();
    final List<MoreCategoryChoice> pointed = <MoreCategoryChoice>[
      for (final MapEntry<String, String> overlap in ReadyMadeCategories.overlaps.entries)
        if (wordOf(overlap.key).toLowerCase().contains(needle))
          for (final Category c in shown)
            if (c.key == overlap.value && !found.contains(c)) MoreCategoryChoice(c, via: wordOf(overlap.key)),
    ];
    final List<MoreWordChoice> matchingWords = <MoreWordChoice>[
      for (final (String _, List<MoreWordChoice> group) in words) ...group.where((MoreWordChoice w) => w.word.toLowerCase().contains(needle)),
    ];
    final bool exact = taken.contains(needle) ||
        matchingWords.any((MoreWordChoice w) => w.word.toLowerCase() == needle) ||
        pointed.any((MoreCategoryChoice c) => c.via!.toLowerCase() == needle);
    return <MoreWell>[
      ...found.map(MoreCategoryChoice.new),
      ..._firstPerCategory(pointed),
      ...matchingWords,
      if (!exact) MoreSaveTyped(name),
    ];
  }

  // why: several overlap words can point at one built-in ("ca" matches Cab and Car); it shows once.
  static List<MoreCategoryChoice> _firstPerCategory(List<MoreCategoryChoice> pointed) => <MoreCategoryChoice>[
        for (int i = 0; i < pointed.length; i++)
          if (pointed.indexWhere((MoreCategoryChoice c) => c.category == pointed[i].category) == i) pointed[i],
      ];
}
