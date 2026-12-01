import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/errors/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/amount_input.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../../habits/habits.dart';
import '../../../ledger/ledger.dart';
import 'add_entry_event.dart';
import 'add_entry_state.dart';

/// Owns the Add tray (SPEC FR-AD): the amount, Spent/Got, date, note and the save on a tile tap.
///
/// Created per tray opening by the route, with the Home summary for the preview line and the
/// entry being edited, if any. The page closes the tray on [AddEntryFinished].
class AddEntryBloc extends Bloc<AddEntryEvent, AddEntryState> {
  AddEntryBloc({
    required this._saveEntry,
    required this._deleteEntry,
    required this._addOwnCategory,
    required this._haptics,
    required Clock clock,
    required List<Category> categories,
    Option<CycleSummary> summary = const Option<CycleSummary>.none(),
    Option<Entry> editing = const Option<Entry>.none(),
    EntryKind kind = EntryKind.spent,
    Option<UsualSpend> usual = const Option<UsualSpend>.none(),
  })  : _categories = categories,
        _summary = summary,
        super(AddEntryEditing(_withUsual(_initialForm(clock.today(), categories, summary, editing, kind), usual))) {
    on<AddEntryKindChanged>(_onKindChanged);
    on<AddEntryKeyPressed>(
      (AddEntryKeyPressed event, Emitter<AddEntryState> emit) =>
          _editAmount(emit, (int rupees) => AmountInput.append(rupees, event.key)),
    );
    on<AddEntryQuickAdded>(
      (AddEntryQuickAdded event, Emitter<AddEntryState> emit) =>
          _editAmount(emit, (int current) => AmountInput.add(current, event.rupees)),
    );
    on<AddEntryBackspacePressed>(
      (AddEntryBackspacePressed event, Emitter<AddEntryState> emit) =>
          _editAmount(emit, (int rupees) => Option<int>.of(AmountInput.backspace(rupees))),
    );
    on<AddEntryCleared>(
      (AddEntryCleared event, Emitter<AddEntryState> emit) => _editAmount(emit, (int _) => const Option<int>.of(0)),
    );
    on<AddEntryNextPressed>(_onNextPressed);
    on<AddEntryBackPressed>(_onBackPressed);
    on<AddEntryDateChanged>(_onDateChanged);
    on<AddEntryNoteChanged>(
      (AddEntryNoteChanged event, Emitter<AddEntryState> emit) => _update(emit, (EntryForm form) => form.copyWith(note: event.note)),
    );
    // why: a second tap on a tile or Delete while the first write is in flight must not save or
    // delete twice; Delete has no in-between state to guard on.
    on<AddEntryCategoryPicked>(_onCategoryPicked, transformer: droppable());
    on<AddEntryUsualPicked>(_onUsualPicked, transformer: droppable());
    on<AddEntryDeleteRequested>(_onDeleteRequested, transformer: droppable());
    on<AddEntrySplitRequested>(_onSplitRequested, transformer: droppable());
    on<AddEntryMoreOpened>(
      (AddEntryMoreOpened event, Emitter<AddEntryState> emit) => _update(emit, (EntryForm form) => form.copyWith(step: AddEntryStep.more)),
    );
    on<AddEntryNewCategoryNameChanged>(
      (AddEntryNewCategoryNameChanged event, Emitter<AddEntryState> emit) =>
          _update(emit, (EntryForm form) => form.copyWith(draftName: event.name)),
    );
    on<AddEntryIconStepOpened>(
      (AddEntryIconStepOpened event, Emitter<AddEntryState> emit) =>
          _update(emit, (EntryForm form) => form.copyWith(step: AddEntryStep.newIcon)),
    );
    on<AddEntryReadyMadePicked>(_onReadyMadePicked, transformer: droppable());
    on<AddEntryIconPicked>(_onIconPicked);
    on<AddEntryNewCategorySaved>(_onNewCategorySaved, transformer: droppable());
  }

  /// How far back dates may go when no summary is available (about two months).
  static const int fallbackHistoryDays = 62;

  final SaveEntry _saveEntry;
  final DeleteEntry _deleteEntry;
  final AddOwnCategory _addOwnCategory;
  final Haptics _haptics;
  final List<Category> _categories;

  /// Every category the tray was opened with, hidden ones too, so the *More* sheet can say what a
  /// typed name already belongs to (FR-AD-9 AC-4).
  List<Category> get categories => _categories;
  final Option<CycleSummary> _summary;

  /// Switches between *Spent* and *Got*; the amount is kept and the pill goes (FR-AD-10 AC-3).
  void _onKindChanged(AddEntryKindChanged event, Emitter<AddEntryState> emit) {
    unawaited(_haptics.tick());
    _update(
      emit,
      (EntryForm form) => form.copyWith(kind: event.kind, tiles: _tilesFor(_categories, event.kind), usual: _noUsual),
    );
  }

  /// Opens step 2 when there is an amount (FR-AD-4).
  void _onNextPressed(AddEntryNextPressed event, Emitter<AddEntryState> emit) {
    if (state.form.rupees > 0) {
      _update(emit, (EntryForm form) => form.copyWith(step: AddEntryStep.category));
    }
  }

  /// Goes back one step: icon → More → grid → amount; on the amount step the page closes the
  /// tray instead. What was typed is kept (FR-AD-7, FR-AD-9 AC-5).
  void _onBackPressed(AddEntryBackPressed event, Emitter<AddEntryState> emit) {
    final AddEntryStep? previous = switch (state.form.step) {
      AddEntryStep.amount => null,
      AddEntryStep.category => AddEntryStep.amount,
      AddEntryStep.newIcon => AddEntryStep.more,
      AddEntryStep.more => AddEntryStep.category,
    };
    if (previous != null) {
      _update(emit, (EntryForm form) => form.copyWith(step: previous));
    }
  }

  /// Sets the new category's icon and returns to the *More* sheet; the name's own icon means
  /// "follow the name" again (FR-AD-9 AC-3).
  void _onIconPicked(AddEntryIconPicked event, Emitter<AddEntryState> emit) => _update(
        emit,
        (EntryForm form) => form.copyWith(
          step: AddEntryStep.more,
          draftIcon: event.iconKey == CategoryIcon.forName(form.draftName) ? const Option<String>.none() : Option<String>.of(event.iconKey),
        ),
      );

  /// Finds or makes the category the typed name belongs to, then saves the entry in it (FR-AD-9 AC-4).
  Future<void> _onNewCategorySaved(AddEntryNewCategorySaved event, Emitter<AddEntryState> emit) async {
    final AddEntryState current = state;
    if (current is! AddEntryEditing || current.form.draftName.trim().isEmpty) {
      return;
    }
    await _saveInNamed(emit, current.form, NewCategory(name: current.form.draftName, iconKey: current.form.draftIconKey, labels: event.labels));
  }

  /// Saves the entry in the ready-made word's category, made on first use (FR-AD-9 AC-8, D244).
  Future<void> _onReadyMadePicked(AddEntryReadyMadePicked event, Emitter<AddEntryState> emit) async {
    final AddEntryState current = state;
    if (current is! AddEntryEditing) {
      return;
    }
    await _saveInNamed(emit, current.form, NewCategory(name: event.word, iconKey: event.iconKey, labels: event.labels));
  }

  Future<void> _saveInNamed(Emitter<AddEntryState> emit, EntryForm form, NewCategory named) async {
    emit(AddEntrySaving(form));
    final Either<Failure, (Category, Entry)> saved = await _addOwnCategory(named)
        .flatMap(
          (Category category) => _saveEntry(SaveEntryParams(_draftIn(form, category.id), replacing: form.editing.map((Entry e) => e.id)))
              .map((Entry entry) => (category, entry)),
        )
        .run();
    final Either<Failure, Entry> entry = saved.map(((Category, Entry) pair) => pair.$2);
    _finishOrFail(
      emit,
      entry,
      form,
      saved: _newSpent(form, entry),
      made: _offersUndo(form) ? saved.toOption().filter(((Category, Entry) pair) => !_wasShown(pair.$1)) : const Option<(Category, Entry)>.none(),
    );
  }

  // why: Undo deletes the entry, so it is offered only for a new entry, and only on the More
  // sheet (FR-AD-9 AC-8); undoing an edit would delete the entry instead of moving it back.
  static bool _offersUndo(EntryForm form) => form.editing.isNone() && form.step == AddEntryStep.more;

  // why: a category hidden when the tray opened counts as made: Undo should hide it again.
  bool _wasShown(Category category) => _categories.any((Category c) => c.id == category.id && !c.hidden);

  static EntryDraft _draftIn(EntryForm form, int categoryId) =>
      EntryDraft(amount: form.amount, kind: form.kind, categoryId: categoryId, date: form.date, note: form.note);

  /// Sets the entry's date, kept between the earliest allowed day and today (BR-10).
  void _onDateChanged(AddEntryDateChanged event, Emitter<AddEntryState> emit) => _update(emit, (EntryForm form) {
        final CalendarDate notFuture = event.date.isAfter(form.today) ? form.today : event.date;
        return form.copyWith(date: notFuture.isBefore(form.earliestDate) ? form.earliestDate : notFuture);
      });

  Future<void> _onCategoryPicked(AddEntryCategoryPicked event, Emitter<AddEntryState> emit) async {
    final AddEntryState current = state;
    if (current is! AddEntryEditing) {
      return;
    }
    final EntryForm form = current.form;
    final int categoryId = event.categoryId;
    emit(AddEntrySaving(form, categoryId: categoryId));
    final Either<Failure, Entry> saved = await _saveEntry(
      SaveEntryParams(_draftIn(form, categoryId), replacing: form.editing.map((Entry entry) => entry.id)),
    ).run();
    _finishOrFail(emit, saved, form, categoryId: categoryId, saved: _newSpent(form, saved));
  }

  /// Saves the pill's amount in its category, today, with no note (FR-AD-10 AC-4); a failure
  /// keeps the pill, so a tap tries again.
  Future<void> _onUsualPicked(AddEntryUsualPicked event, Emitter<AddEntryState> emit) async {
    final AddEntryState current = state;
    final UsualSpend? usual = current.form.usual.toNullable();
    if (current is! AddEntryEditing || usual == null) {
      return;
    }
    final EntryForm form = current.form;
    final int categoryId = usual.category.id;
    emit(AddEntrySaving(form, categoryId: categoryId));
    final Either<Failure, Entry> saved = await _saveEntry(
      SaveEntryParams(EntryDraft(amount: usual.amount, kind: EntryKind.spent, categoryId: categoryId, date: form.today)),
    ).run();
    _finishOrFail(emit, saved, form, categoryId: categoryId, added: saved.toOption(), saved: saved.toOption());
  }

  /// Deletes the entry being edited and closes the tray; does nothing when adding.
  Future<void> _onDeleteRequested(AddEntryDeleteRequested event, Emitter<AddEntryState> emit) async {
    final AddEntryState current = state;
    final Entry? editing = current.form.editing.toNullable();
    if (current is! AddEntryEditing || editing == null) {
      return;
    }
    final Either<Failure, Entry> deleted = await _deleteEntry(editing.id).run();
    _finishOrFail(emit, deleted, current.form);
  }

  /// Closes the tray on the entry being edited so the app opens the split sheet; saves nothing (FR-PO-2).
  void _onSplitRequested(AddEntrySplitRequested event, Emitter<AddEntryState> emit) {
    final AddEntryState current = state;
    if (current is AddEntryEditing && current.form.canSplit) {
      emit(AddEntryFinished(current.form, split: current.form.editing));
    }
  }

  /// A new *Spent* entry that was saved, for the snackbar's *Split* (FR-PO-1); [None] otherwise.
  static Option<Entry> _newSpent(EntryForm form, Either<Failure, Entry> result) =>
      form.editing.isNone() && form.kind == EntryKind.spent ? result.toOption() : const Option<Entry>.none();

  void _finishOrFail(
    Emitter<AddEntryState> emit,
    Either<Failure, Entry> result,
    EntryForm form, {
    int? categoryId,
    Option<Entry> added = const Option<Entry>.none(),
    Option<Entry> saved = const Option<Entry>.none(),
    Option<(Category, Entry)> made = const Option<(Category, Entry)>.none(),
  }) =>
      result.match(
        (Failure failure) {
          AppLogger.log(tag: 'add_entry.save_failed', data: <String, Object?>{'type': failure.runtimeType.toString()});
          unawaited(_haptics.reject());
          emit(AddEntryEditing(form, failed: true));
        },
        (Entry _) {
          unawaited(_haptics.success());
          emit(AddEntryFinished(form, categoryId: categoryId, added: added, saved: saved, made: made));
        },
      );

  void _editAmount(Emitter<AddEntryState> emit, Option<int> Function(int rupees) edit) {
    final AddEntryState current = state;
    if (current is! AddEntryEditing) {
      return;
    }
    edit(current.form.rupees).match(
      () {
        unawaited(_haptics.reject());
        emit(AddEntryEditing(current.form.copyWith(usual: _noUsual), rejections: current.rejections + 1));
      },
      (int rupees) {
        unawaited(_haptics.tick());
        _update(emit, (EntryForm form) => form.copyWith(rupees: rupees, usual: _noUsual));
      },
    );
  }

  void _update(Emitter<AddEntryState> emit, EntryForm Function(EntryForm form) change) {
    final AddEntryState current = state;
    if (current is! AddEntryEditing) {
      return;
    }
    final EntryForm changed = change(current.form);
    emit(AddEntryEditing(changed.copyWith(preview: _previewFor(changed, _summary)), rejections: current.rejections));
  }

  // why: any input hides the pill for good, a refused key and a leading zero too; it only
  // comes back when the tray opens again (FR-AD-10 AC-3).
  static const Option<UsualSpend> _noUsual = Option<UsualSpend>.none();

  // why: the pill is for a new Spent entry only, never an edit or a tray opened on Got
  // (FR-AD-10 AC-1). A new form is already at ₹0 and dated today.
  static EntryForm _withUsual(EntryForm form, Option<UsualSpend> usual) =>
      form.editing.isNone() && form.kind == EntryKind.spent ? form.copyWith(usual: usual) : form;

  static EntryForm _initialForm(
    CalendarDate today,
    List<Category> categories,
    Option<CycleSummary> summary,
    Option<Entry> editing,
    EntryKind kind,
  ) {
    final Entry? entry = editing.toNullable();
    final EntryKind startKind = entry?.kind ?? kind;
    final EntryForm form = EntryForm(
      kind: startKind,
      rupees: entry?.paid.floorMajor ?? 0,
      date: entry?.date ?? today,
      today: today,
      earliestDate: summary.match(
        () => today.addDays(-fallbackHistoryDays),
        (CycleSummary summary) => summary.earliestEntryDate,
      ),
      tiles: _tilesFor(categories, startKind),
      note: entry?.note ?? '',
      editing: editing,
    );
    return form.copyWith(preview: _previewFor(form, summary));
  }

  // why: a hidden category of the user's own keeps its entries but leaves the tray (D138).
  static List<Category> _tilesFor(List<Category> categories, EntryKind kind) =>
      categories.where((Category category) => category.kind == kind && !category.hidden).toList()
        ..sort((Category a, Category b) => a.sort.compareTo(b.sort));

  // why: an edited entry from today is already inside spentToday, so only the change counts. The form
  // holds what was paid, so it is set against the entry's paid, not its part (a split entry's part is
  // less); the shares stay as they are, so the change is all the user's. A bill
  // the app posted sits in the pool, not spentToday (D119), so "left today" doesn't describe its change.
  static Option<SpendPreview> _previewFor(EntryForm form, Option<CycleSummary> summary) {
    final bool editingABill = form.editing.filter((Entry entry) => entry.recurringId != null).isSome();
    if (form.kind != EntryKind.spent || form.rupees == 0 || form.date != form.today || editingABill) {
      return const Option<SpendPreview>.none();
    }
    final Money alreadyCounted = form.editing
        .filter((Entry entry) => entry.kind == EntryKind.spent && entry.date == form.today)
        .match(() => Money.zero, (Entry entry) => entry.paid);
    return summary.map((CycleSummary summary) => SafeToSpend.previewSpend(summary, form.amount - alreadyCounted));
  }
}
