import 'package:equatable/equatable.dart';

import '../../../ledger/ledger.dart';

/// What happens around the "Saved ₹2,400 to Food" notice (SPEC FR-PO-1).
sealed class SavedNoticeEvent extends Equatable {
  const SavedNoticeEvent();
}

/// The Add tray saved [entry], a new *Spent* entry in [category], by a tile or *Save in {name}*.
final class SavedNoticeOffered extends SavedNoticeEvent {
  const SavedNoticeOffered({required this.entry, required this.category});

  final Entry entry;
  final Category category;

  @override
  List<Object?> get props => <Object?>[entry, category];
}

/// The user tapped Undo on the notice for [entry].
final class SavedNoticeUndoRequested extends SavedNoticeEvent {
  const SavedNoticeUndoRequested(this.entry);

  final Entry entry;

  @override
  List<Object?> get props => <Object?>[entry];
}
