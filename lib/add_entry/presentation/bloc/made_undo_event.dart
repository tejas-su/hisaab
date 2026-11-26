import 'package:equatable/equatable.dart';

import '../../../ledger/ledger.dart';

/// What happens around the Undo after a tap on the *More* sheet made a category (FR-AD-9 AC-8, D226).
sealed class MadeUndoEvent extends Equatable {
  const MadeUndoEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// The tray saved [entry] in [category], which that tap made or brought back; offer Undo.
final class MadeUndoOffered extends MadeUndoEvent {
  const MadeUndoOffered({required this.category, required this.entry});

  final Category category;
  final Entry entry;

  @override
  List<Object?> get props => <Object?>[category, entry];
}

/// The user tapped Undo on the "Saved in Chai" notice.
final class MadeUndoRequested extends MadeUndoEvent {
  const MadeUndoRequested({required this.category, required this.entry});

  final Category category;
  final Entry entry;

  @override
  List<Object?> get props => <Object?>[category, entry];
}
