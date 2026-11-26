import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/errors/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../ledger/ledger.dart';
import 'made_undo_event.dart';
import 'made_undo_state.dart';

/// Offers and performs the Undo after a tap on the *More* sheet made a category (FR-AD-9 AC-8,
/// D226). The tray's own bloc closes with the tray, and Home's snackbar host sits under the
/// shell, so this small bloc lives in the shell, as `AffordUndoBloc` does for Spends.
///
/// Driven by the route that opens the tray ([MadeUndoOffered]) and by the notice's Undo.
class MadeUndoBloc extends Bloc<MadeUndoEvent, MadeUndoState> {
  MadeUndoBloc({required this._deleteEntry, required this._setHidden, required this._haptics}) : super(const MadeUndoIdle()) {
    on<MadeUndoOffered>((MadeUndoOffered event, Emitter<MadeUndoState> emit) => emit(MadeUndoShown(category: event.category, entry: event.entry)));
    // why: no transformer: the notice closes on its one Undo tap, so a second can't arrive.
    on<MadeUndoRequested>(_onUndoRequested);
  }

  final DeleteEntry _deleteEntry;
  final SetCategoryHidden _setHidden;
  final Haptics _haptics;

  // why: hidden, not deleted: once its one entry is gone the category is empty, and tapping the
  // word again brings the same one back (D138), so a slip leaves no trace.
  Future<void> _onUndoRequested(MadeUndoRequested event, Emitter<MadeUndoState> emit) async {
    final Either<Failure, Unit> undone = await _deleteEntry(event.entry.id)
        .flatMap((Entry _) => _setHidden(CategoryVisibility(id: event.category.id, hidden: true)))
        .run();
    undone.match(
      (Failure failure) => AppLogger.log(tag: 'add_entry.made_undo_failed', data: <String, Object?>{'type': failure.runtimeType.toString()}),
      (Unit _) {
        unawaited(_haptics.tick());
        emit(const MadeUndoDone());
      },
    );
  }
}
