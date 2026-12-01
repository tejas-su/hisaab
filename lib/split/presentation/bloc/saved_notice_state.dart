import 'package:equatable/equatable.dart';

import '../../../ledger/ledger.dart';

/// What the page in view shows after a new *Spent* save (SPEC FR-PO-1).
sealed class SavedNoticeState extends Equatable {
  const SavedNoticeState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Nothing to show.
final class SavedNoticeIdle extends SavedNoticeState {
  const SavedNoticeIdle();
}

/// [entry] was saved in [category]: the page shows "Saved ₹2,400 to Food" with *Split* and *Undo*.
/// [made] is true when the save made [category], so Undo hides it again (FR-AD-9 AC-8).
final class SavedNoticeShown extends SavedNoticeState {
  const SavedNoticeShown({required this.entry, required this.category, this.made = false});

  final Entry entry;
  final Category category;
  final bool made;

  @override
  List<Object?> get props => <Object?>[entry, category, made];
}

/// The entry was deleted by Undo: the page announces "Undone.".
final class SavedNoticeUndone extends SavedNoticeState {
  const SavedNoticeUndone();
}

/// The Undo could not be written; the page says "Couldn't save. Try again." and the entry stays.
final class SavedNoticeUndoFailed extends SavedNoticeState {
  const SavedNoticeUndoFailed();
}
