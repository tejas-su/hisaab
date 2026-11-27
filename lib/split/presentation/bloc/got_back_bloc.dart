import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/haptics.dart';
import '../../../core/money/amount_input.dart';
import '../../../core/money/money.dart';
import 'got_back_event.dart';
import 'got_back_state.dart';

/// Owns the *Got it back* keypad (FR-PO-6): the amount typed, capped at what the person owes
/// (E175). Driven by the keypad and *All of it*; *Save* goes to the `ComingBackBloc`.
class GotBackBloc extends Bloc<GotBackEvent, GotBackState> {
  GotBackBloc({required Money owed, required this._haptics}) : super(GotBackState(owed: owed)) {
    on<GotBackKeyPressed>(
      (GotBackKeyPressed event, Emitter<GotBackState> emit) => _type(emit, AmountInput.append(state.rupees, event.key)),
    );
    on<GotBackBackspacePressed>(
      (GotBackBackspacePressed _, Emitter<GotBackState> emit) => _type(emit, Option<int>.of(AmountInput.backspace(state.rupees))),
    );
    on<GotBackCleared>((GotBackCleared _, Emitter<GotBackState> emit) => _type(emit, const Option<int>.of(0)));
    on<GotBackAllPressed>(
      (GotBackAllPressed _, Emitter<GotBackState> emit) => _type(emit, Option<int>.of(state.allSelected ? 0 : state.owed.floorMajor)),
    );
  }

  final Haptics _haptics;

  void _type(Emitter<GotBackState> emit, Option<int> typed) {
    final int? rupees = typed.filter((int r) => !(Money.fromMajor(r, currency: state.owed.currency) > state.owed)).toNullable();
    if (rupees == null) {
      unawaited(_haptics.reject());
      emit(state.copyWith(rejections: state.rejections + 1));
      return;
    }
    unawaited(_haptics.tick());
    emit(state.copyWith(rupees: rupees));
  }
}
