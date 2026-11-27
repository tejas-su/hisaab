import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/errors/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../ledger/ledger.dart';
import 'saved_notice_event.dart';
import 'saved_notice_state.dart';

/// Offers and performs the Undo of a new *Spent* save, whose notice also offers *Split* (SPEC
/// FR-PO-1, D229). The Add tray's own bloc closes with the tray, so this small bloc lives with
/// the main screen, like `AffordUndoBloc`.
///
/// Driven by whoever opens the tray, which passes a new save on as [SavedNoticeOffered], and by
/// the notice's Undo.
class SavedNoticeBloc extends Bloc<SavedNoticeEvent, SavedNoticeState> {
  SavedNoticeBloc({required this._deleteEntry, required this._haptics}) : super(const SavedNoticeIdle()) {
    on<SavedNoticeOffered>(
      (SavedNoticeOffered event, Emitter<SavedNoticeState> emit) => emit(SavedNoticeShown(entry: event.entry, category: event.category)),
    );
    // why: a second Undo while the first is written is dropped, so nothing is deleted twice.
    on<SavedNoticeUndoRequested>(_onUndoRequested, transformer: droppable());
  }

  final DeleteEntry _deleteEntry;
  final Haptics _haptics;

  Future<void> _onUndoRequested(SavedNoticeUndoRequested event, Emitter<SavedNoticeState> emit) async {
    final Either<Failure, Entry> deleted = await _deleteEntry(event.entry.id).run();
    deleted.match(
      (Failure failure) {
        AppLogger.log(tag: 'saved_notice.undo_failed', data: <String, Object?>{'type': failure.runtimeType.toString()});
        unawaited(_haptics.reject());
        emit(const SavedNoticeUndoFailed());
      },
      (Entry _) {
        unawaited(_haptics.tick());
        emit(const SavedNoticeUndone());
      },
    );
  }
}
