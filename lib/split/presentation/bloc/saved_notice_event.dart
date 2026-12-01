import 'package:equatable/equatable.dart';

import '../../../ledger/ledger.dart';

/// What happens around the "Saved ₹2,400 to Food" notice (SPEC FR-PO-1).
sealed class SavedNoticeEvent extends Equatable {
  const SavedNoticeEvent();
}

/// The Add tray saved [entry], a new *Spent* entry in [category], by a tile or the *More* sheet.
/// [made] is true when that save made [category], or brought it back from hidden (FR-AD-9 AC-8).
final class SavedNoticeOffered extends SavedNoticeEvent {
  const SavedNoticeOffered({required this.entry, required this.category, this.made = false});

  final Entry entry;
  final Category category;
  final bool made;

  @override
  List<Object?> get props => <Object?>[entry, category, made];
}

/// The user tapped Undo on the notice for [entry]; [made] hides the category the save made too.
final class SavedNoticeUndoRequested extends SavedNoticeEvent {
  const SavedNoticeUndoRequested(this.entry, {this.made = false});

  final Entry entry;
  final bool made;

  @override
  List<Object?> get props => <Object?>[entry, made];
}
