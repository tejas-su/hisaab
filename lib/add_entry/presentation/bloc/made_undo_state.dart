import 'package:equatable/equatable.dart';

import '../../../ledger/ledger.dart';

/// What Home shows for the Undo of a category the *More* sheet made (FR-AD-9 AC-8, D226).
sealed class MadeUndoState extends Equatable {
  const MadeUndoState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Nothing to undo.
final class MadeUndoIdle extends MadeUndoState {
  const MadeUndoIdle();
}

/// Home shows "Saved in Chai" with *Undo*.
final class MadeUndoShown extends MadeUndoState {
  const MadeUndoShown({required this.category, required this.entry});

  final Category category;
  final Entry entry;

  @override
  List<Object?> get props => <Object?>[category, entry];
}

/// The entry is gone and the category hidden again; Home announces "Undone.".
final class MadeUndoDone extends MadeUndoState {
  const MadeUndoDone();
}
