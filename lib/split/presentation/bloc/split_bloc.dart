import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/errors/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/amount_input.dart';
import '../../../core/money/money.dart';
import '../../../ledger/ledger.dart';
import 'split_event.dart';
import 'split_state.dart';

/// Owns the split sheet for one entry (FR-PO-3, BR-25): who it was for and each person's share.
///
/// Driven by the sheet's name chips, the *+ Name* field, the share keypad and *Done*. Picking or
/// removing a person re-splits evenly; typing a share keeps the others and leaves you the difference.
class SplitBloc extends Bloc<SplitEvent, SplitState> {
  SplitBloc({
    required this._entry,
    required this._shares,
    required this._splitEntry,
    required this._haptics,
  }) : super(const SplitLoading()) {
    // why: the newest read wins, so a slow, older one can't land stale chips last.
    on<SplitStarted>(_onStarted, transformer: restartable());
    on<SplitPersonToggled>(_onToggled);
    on<SplitNameAdded>(_onNameAdded);
    on<SplitAmountOpened>(_onAmountOpened);
    on<SplitAmountClosed>((SplitAmountClosed _, Emitter<SplitState> emit) => _closeAmount(emit));
    on<SplitKeyPressed>(
      (SplitKeyPressed event, Emitter<SplitState> emit) =>
          _type(emit, (int rupees, bool fresh) => AmountInput.append(fresh ? 0 : rupees, event.key)),
    );
    on<SplitBackspacePressed>(
      (SplitBackspacePressed _, Emitter<SplitState> emit) =>
          _type(emit, (int rupees, bool _) => Option<int>.of(AmountInput.backspace(rupees))),
    );
    on<SplitShareCleared>((SplitShareCleared _, Emitter<SplitState> emit) => _type(emit, (int _, bool _) => const Option<int>.of(0)));
    // why: a second tap on Done while the first write is in flight must not save twice.
    on<SplitDonePressed>(_onDone, transformer: droppable());
  }

  final Entry _entry;
  final SharesRepository _shares;
  final SplitEntry _splitEntry;
  final Haptics _haptics;

  // why: without the people the chips are empty, but the entry's own split still shows and saves
  // unchanged, so a failed read never clears it.
  Future<void> _onStarted(SplitStarted event, Emitter<SplitState> emit) async {
    final Either<Failure, List<Person>> people = await _shares.people().run();
    emit(SplitEditing(
      entry: _entry,
      people: people.getOrElse((Failure _) => const <Person>[]),
      picked: _entry.shares.map((EntryShare s) => s.personId).toList(),
      shares: _entry.shares,
      failed: people.isLeft(),
    ));
  }

  void _onToggled(SplitPersonToggled event, Emitter<SplitState> emit) {
    final SplitState current = state;
    if (current is! SplitEditing) {
      return;
    }
    final bool picked = current.picked.contains(event.personId);
    if (!picked && !SplitMaths.canAdd(current.paid, current.picked.length)) {
      _reject(emit, current);
      return;
    }
    final List<int> next = picked
        ? current.picked.where((int id) => id != event.personId).toList()
        : <int>[...current.picked, event.personId];
    unawaited(_haptics.tick());
    emit(_splitEvenly(current, next));
  }

  Future<void> _onNameAdded(SplitNameAdded event, Emitter<SplitState> emit) async {
    final Either<Failure, Person> named = await _shares.personNamed(event.name).run();
    final SplitState current = state;
    if (current is! SplitEditing) {
      return;
    }
    named.match((Failure _) => _reject(emit, current), (Person person) => _pickNamed(emit, current, person));
  }

  void _pickNamed(Emitter<SplitState> emit, SplitEditing current, Person person) {
    final bool picked = current.picked.contains(person.id);
    if (!picked && !SplitMaths.canAdd(current.paid, current.picked.length)) {
      _reject(emit, current);
      return;
    }
    final SplitEditing named = current.copyWith(
      people: <Person>[person, ...current.people.where((Person p) => p.id != person.id)],
      namesAdded: current.namesAdded + 1,
    );
    unawaited(_haptics.tick());
    emit(picked ? named : _splitEvenly(named, <int>[...current.picked, person.id]));
  }

  void _onAmountOpened(SplitAmountOpened event, Emitter<SplitState> emit) {
    final SplitState current = state;
    // why: SplitMaths.withShare ignores an id with no share, so only a picked person may open.
    if (current is! SplitEditing || !current.picked.contains(event.personId)) {
      return;
    }
    emit(current.copyWith(editing: Option<int>.of(event.personId), fresh: true));
  }

  void _closeAmount(Emitter<SplitState> emit) {
    final SplitState current = state;
    if (current is SplitEditing) {
      emit(current.copyWith(editing: const Option<int>.none(), fresh: false));
    }
  }

  void _type(Emitter<SplitState> emit, Option<int> Function(int rupees, bool fresh) edit) {
    final SplitState current = state;
    final int? personId = current is SplitEditing ? current.editing.toNullable() : null;
    if (current is! SplitEditing || personId == null) {
      return;
    }
    final int rupees = current.shares.firstWhere((EntryShare s) => s.personId == personId).amount.floorMajor;
    edit(rupees, current.fresh)
        .flatMap((int typed) => SplitMaths.withShare(current.paid, current.shares, personId, Money.fromMajor(typed, currency: current.paid.currency)))
        .match(() => _reject(emit, current), (List<EntryShare> shares) {
          unawaited(_haptics.tick());
          emit(current.copyWith(shares: shares, fresh: false));
        });
  }

  Future<void> _onDone(SplitDonePressed event, Emitter<SplitState> emit) async {
    // why: no state guard; `droppable()` alone keeps a second tap from saving twice.
    final SplitEditing? current = switch (state) {
      final SplitEditing editing => editing,
      SplitSaving(:final SplitEditing editing) => editing,
      SplitLoading() || SplitSaved() => null,
    };
    if (current == null) {
      return;
    }
    emit(SplitSaving(current));
    // why: a share typed down to ₹0 means that person owes nothing, and a share is always above ₹0.
    final List<EntryShare> owed = current.shares.where((EntryShare s) => !s.amount.isZero).toList();
    final Either<Failure, Unit> saved = await _splitEntry(SplitEntryParams(entry: _entry, shares: owed)).run();
    saved.match(
      (Failure failure) {
        AppLogger.log(tag: 'split.save_failed', data: <String, Object?>{'failure': failure.runtimeType.toString()});
        emit(current.copyWith(failed: true));
      },
      (Unit _) {
        unawaited(_haptics.success());
        emit(const SplitSaved());
      },
    );
  }

  SplitEditing _splitEvenly(SplitEditing current, List<int> picked) =>
      current.copyWith(picked: picked, shares: SplitMaths.even(current.paid, picked), editing: const Option<int>.none());

  void _reject(Emitter<SplitState> emit, SplitEditing current) {
    unawaited(_haptics.reject());
    emit(current.copyWith(rejections: current.rejections + 1));
  }
}
