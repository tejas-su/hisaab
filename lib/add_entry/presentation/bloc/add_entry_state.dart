import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../habits/habits.dart';
import '../../../ledger/ledger.dart';

/// The tray's steps (SPEC FR-AD-1, FR-AD-5, FR-AD-9).
enum AddEntryStep {
  amount,
  category,

  /// Picking the icon of a category being made on the *More* sheet.
  newIcon,

  /// The *More* sheet: own categories past the grid, the ready-made words and the name box
  /// (D243, D244, D245).
  more,
}

/// Everything the tray has collected so far.
final class EntryForm extends Equatable {
  const EntryForm({
    required this.kind,
    required this.rupees,
    required this.date,
    required this.today,
    required this.earliestDate,
    required this.tiles,
    this.note = '',
    this.step = AddEntryStep.amount,
    this.editing = const Option<Entry>.none(),
    this.preview = const Option<SpendPreview>.none(),
    this.draftName = '',
    this.draftIcon = const Option<String>.none(),
    this.usual = const Option<UsualSpend>.none(),
  });

  final EntryKind kind;

  /// Whole rupees typed; 0 means nothing typed yet.
  final int rupees;
  final CalendarDate date;
  final CalendarDate today;

  /// The oldest date the date chip allows (BR-10).
  final CalendarDate earliestDate;

  /// The categories for [kind], in their fixed order (BR-11).
  final List<Category> tiles;
  final String note;
  final AddEntryStep step;

  /// The entry being edited (FR-AD-8); [None] when adding.
  final Option<Entry> editing;

  /// What this amount does to today, for *Spent* entries dated today (FR-AD-3).
  final Option<SpendPreview> preview;

  /// The name typed for a new category (FR-AD-9); kept until the tray closes.
  final String draftName;

  /// The icon key the user picked for the new category; [None] follows the name.
  final Option<String> draftIcon;

  /// The *your usual* pill to offer (FR-AD-10): [Some] only from the tray's first frame until
  /// the first input, [None] in every other case.
  final Option<UsualSpend> usual;

  Money get amount => Money.fromMajor(rupees);

  /// Whether the *Some was for others* row shows (FR-PO-2): editing a splittable entry whose amount,
  /// kind, date and note are all as saved, so the split sheet opens on what is stored.
  bool get canSplit => editing.match(
        () => false,
        (Entry entry) =>
            entry.isSplittable &&
            amount == entry.paid &&
            kind == entry.kind &&
            date == entry.date &&
            note == (entry.note ?? ''),
      );

  /// The new category's icon: the one picked, or the one its name suggests (D138).
  String get draftIconKey => draftIcon.getOrElse(() => CategoryIcon.forName(draftName));

  List<Category> get _own => tiles.where((Category c) => c.isOwn).toList();

  // why: Got has no categories of the user's own, so every own-count rule is Spent only (D138).
  int get _ownCount => kind == EntryKind.spent ? _own.length : 0;

  bool get _hasMore => _ownCount >= OwnCategories.gridSlots;

  /// The tiles on the grid: all of them, or from 4 own, the built-in ones and own #1–3, so
  /// slot 12 can be *More* (D243).
  List<Category> get gridTiles => _hasMore
      ? <Category>[...tiles.where((Category c) => !c.isOwn), ..._own.take(OwnCategories.gridSlots - 1)]
      : tiles;

  /// The user's own categories behind *More*, oldest first; empty while they all fit (D243).
  List<Category> get moreTiles => _hasMore ? _own.skip(OwnCategories.gridSlots - 1).toList() : const <Category>[];

  /// Whether the grid ends with the *More* tile: on *Spent* always, as it is where categories are
  /// made (D245).
  bool get showsMore => kind == EntryKind.spent;

  /// Whether the *More* step offers *New*: past the grid and under the cap (D243).
  bool get canAddMore => _hasMore && _ownCount < OwnCategories.max;

  /// Returns a copy with the given fields replaced.
  EntryForm copyWith({
    EntryKind? kind,
    int? rupees,
    CalendarDate? date,
    List<Category>? tiles,
    String? note,
    AddEntryStep? step,
    Option<SpendPreview>? preview,
    String? draftName,
    Option<String>? draftIcon,
    Option<UsualSpend>? usual,
  }) =>
      EntryForm(
        kind: kind ?? this.kind,
        rupees: rupees ?? this.rupees,
        date: date ?? this.date,
        today: today,
        earliestDate: earliestDate,
        tiles: tiles ?? this.tiles,
        note: note ?? this.note,
        step: step ?? this.step,
        editing: editing,
        preview: preview ?? this.preview,
        draftName: draftName ?? this.draftName,
        draftIcon: draftIcon ?? this.draftIcon,
        usual: usual ?? this.usual,
      );

  @override
  List<Object?> get props =>
      <Object?>[kind, rupees, date, today, earliestDate, tiles, note, step, editing, preview, draftName, draftIcon, usual];
}

/// The Add tray's situation.
sealed class AddEntryState extends Equatable {
  const AddEntryState(this.form);

  final EntryForm form;
}

/// Typing or choosing. [rejections] counts refused keys so the amount shakes; [failed] shows
/// "Couldn't save. Try again." with everything kept (FR-AD-6), in the pill after a pill tap
/// (FR-AD-10 AC-4).
final class AddEntryEditing extends AddEntryState {
  const AddEntryEditing(super.form, {this.rejections = 0, this.failed = false});

  final int rejections;
  final bool failed;

  @override
  List<Object?> get props => <Object?>[form, rejections, failed];
}

/// Saving after a tile or pill tap; that tile or the pill shows the ink flash and further taps
/// are ignored.
final class AddEntrySaving extends AddEntryState {
  const AddEntrySaving(super.form, {this.categoryId});

  /// The tile that was tapped, or the pill's category; null while a new category is being made
  /// (FR-AD-9).
  final int? categoryId;

  @override
  List<Object?> get props => <Object?>[form, categoryId];
}

/// Saved or deleted; the tray closes.
final class AddEntryFinished extends AddEntryState {
  const AddEntryFinished(
    super.form, {
    this.categoryId,
    this.added = const Option<Entry>.none(),
    this.saved = const Option<Entry>.none(),
    this.split = const Option<Entry>.none(),
    this.made = const Option<(Category, Entry)>.none(),
  });

  /// The tile that saved, so it stays flashed while the tray drops; null after a delete.
  final int? categoryId;

  /// The entry one tap on the *your usual* pill saved, which the app offers to undo (BR-10);
  /// [None] after every other save and after a delete.
  final Option<Entry> added;

  /// The new *Spent* entry any save path made (tile, *Save in {name}*, the pill), so the app can
  /// offer *Split* on its snackbar; [None] after an edit, a *Got* save and a delete (FR-PO-1).
  final Option<Entry> saved;

  /// The entry being edited when the user tapped *Some was for others*; nothing was saved
  /// (FR-PO-2).
  final Option<Entry> split;

  /// The category this save made, or brought back from hidden, with the entry saved in it, so
  /// the saved notice's Undo hides it again (FR-AD-9 AC-8); [None] when it saved in a category already shown.
  final Option<(Category, Entry)> made;

  // why: each entry is listed only when there is one, so a finish without them compares exactly
  // as it did before they existed.
  @override
  List<Object?> get props => <Object?>[
        form,
        categoryId,
        ...added.match(() => const <Entry>[], (Entry entry) => <Entry>[entry]),
        ...saved.match(() => const <Entry>[], (Entry entry) => <Entry>[entry]),
        ...split.match(() => const <Entry>[], (Entry entry) => <Entry>[entry]),
        ...made.match(() => const <Object?>[], ((Category, Entry) m) => <Object?>[m.$1, m.$2]),
      ];
}
