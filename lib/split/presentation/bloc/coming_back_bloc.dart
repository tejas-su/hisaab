import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/errors/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/money.dart';
import '../../../core/usecases/use_case.dart';
import '../../../ledger/ledger.dart';
import 'coming_back_event.dart';
import 'coming_back_state.dart';

/// Owns *Coming back* (FR-PO-5, FR-PO-6): who owes the user what, the *Got it back* and
/// *Won't pay* saves with their Undo, and renaming a person.
///
/// Driven by the page (load, *Try again*), its sheets (opening, *Save*, *Count it as mine*), the snackbar's
/// Undo, and every ledger or shares write through [LedgerRepository.changes].
class ComingBackBloc extends Bloc<ComingBackEvent, ComingBackState> {
  ComingBackBloc({
    required this._get,
    required this._giveBack,
    required this._undoGiveBack,
    required this._writeOff,
    required this._undoWriteOff,
    required this._renamePerson,
    required LedgerRepository ledger,
    required this._haptics,
  }) : super(const ComingBackLoading()) {
    // why: the newest read wins, so a slow, older one can't land a stale list last.
    on<ComingBackLoadRequested>((ComingBackLoadRequested _, Emitter<ComingBackState> emit) => _load(emit), transformer: restartable());
    // why: a second tap while a write is in flight must not record it twice.
    on<ComingBackSheetOpened>((ComingBackSheetOpened _, Emitter<ComingBackState> emit) => _clearFailed(emit));
    on<ComingBackGiven>(_onGiven, transformer: droppable());
    on<ComingBackGiveUndone>(
      (ComingBackGiveUndone event, Emitter<ComingBackState> emit) => _undo(emit, _undoGiveBack(event.payback)),
      transformer: droppable(),
    );
    on<ComingBackWrittenOff>(_onWrittenOff, transformer: droppable());
    on<ComingBackRenamed>(_onRenamed, transformer: droppable());
    on<ComingBackWriteOffUndone>(
      (ComingBackWriteOffUndone event, Emitter<ComingBackState> emit) => _undo(emit, _undoWriteOff(event.outcome)),
      transformer: droppable(),
    );
    _changes = ledger.changes.listen((void _) => add(const ComingBackLoadRequested()));
  }

  final GetComingBack _get;
  final GiveBack _giveBack;
  final UndoGiveBack _undoGiveBack;
  final WriteOff _writeOff;
  final UndoWriteOff _undoWriteOff;
  final RenamePerson _renamePerson;
  final Haptics _haptics;
  late final StreamSubscription<void> _changes;

  Future<void> _onGiven(ComingBackGiven event, Emitter<ComingBackState> emit) async {
    _clearFailed(emit);
    final Either<Failure, Payback> given = await _giveBack(GiveBackParams(balance: event.balance, amount: event.amount)).run();
    await given.match(
      (Failure failure) async => _fail(emit, failure),
      (Payback payback) => _saved(emit, GotNotice(payback, event.balance.person.name)),
    );
  }

  Future<void> _onWrittenOff(ComingBackWrittenOff event, Emitter<ComingBackState> emit) async {
    _clearFailed(emit);
    final Either<Failure, WriteOffOutcome> written = await _writeOff(event.balance).run();
    await written.match(
      (Failure failure) async => _fail(emit, failure),
      (WriteOffOutcome outcome) => _saved(emit, WrittenOffNotice(outcome)),
    );
  }

  Future<void> _onRenamed(ComingBackRenamed event, Emitter<ComingBackState> emit) async {
    _clearFailed(emit);
    final Either<Failure, Unit> renamed = await _renamePerson(PersonRename(id: event.person.id, name: event.name)).run();
    await renamed.match(
      (Failure failure) async => failure is PersonNameTakenFailure ? _refuseName(emit) : _fail(emit, failure),
      (Unit _) => _saved(emit, RenamedNotice(event.name.trim())),
    );
  }

  void _refuseName(Emitter<ComingBackState> emit) {
    unawaited(_haptics.reject());
    final ComingBackState current = state;
    if (current is ComingBackReady) {
      emit(ComingBackReady(balances: current.balances, total: current.total, nameTaken: true));
    }
  }

  Future<void> _undo(Emitter<ComingBackState> emit, TaskEither<Failure, Unit> undo) async {
    _clearFailed(emit);
    final Either<Failure, Unit> undone = await undo.run();
    await undone.match((Failure failure) async => _fail(emit, failure), (Unit _) => _load(emit));
  }

  Future<void> _saved(Emitter<ComingBackState> emit, ComingBackNotice notice) async {
    unawaited(_haptics.success());
    await _load(emit, notice: Option<ComingBackNotice>.of(notice));
  }

  Future<void> _load(Emitter<ComingBackState> emit, {Option<ComingBackNotice> notice = const Option<ComingBackNotice>.none()}) async {
    final Either<Failure, List<PersonBalance>> read = await _get(const NoParams()).run();
    emit(read.match(
      (Failure _) => const ComingBackFailed(),
      (List<PersonBalance> balances) => ComingBackReady(
        balances: balances,
        total: balances.fold(Money.zero, (Money sum, PersonBalance b) => sum + b.owed),
        notice: notice,
      ),
    ));
  }

  // why: a failed save writes nothing, so no ledger change reloads the list; without this its line
  // would stay on the next sheet and through the next save (T12).
  void _clearFailed(Emitter<ComingBackState> emit) {
    final ComingBackState current = state;
    if (current is ComingBackReady && (current.failed || current.nameTaken)) {
      emit(ComingBackReady(balances: current.balances, total: current.total, notice: current.notice));
    }
  }

  void _fail(Emitter<ComingBackState> emit, Failure failure) {
    AppLogger.log(tag: 'coming_back.save_failed', data: <String, Object?>{'failure': failure.runtimeType.toString()});
    unawaited(_haptics.reject());
    final ComingBackState current = state;
    if (current is ComingBackReady) {
      emit(ComingBackReady(balances: current.balances, total: current.total, failed: true));
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
