import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../core/errors/failure.dart';
import '../../core/update/app_updater.dart';
import '../../settings/settings.dart';
import 'update_event.dart';
import 'update_state.dart';

/// Offers a newer Play build once per build and says when it is ready to install (D199, D248).
///
/// Driven by [UpdateStarted] on each cold start past onboarding and [UpdateInstallRequested]
/// from the notice. Play's own dialog asks first; a *No thanks* is remembered for that build, so
/// only a later build asks again.
class UpdateBloc extends Bloc<UpdateEvent, UpdateState> {
  UpdateBloc({required this._updater, required this._preferences}) : super(const UpdateIdle()) {
    // why: one check at a time; a second start while Play's dialog is open must not open another.
    on<UpdateStarted>(_onStarted, transformer: droppable());
    on<UpdateInstallRequested>(_onInstallRequested);
  }

  final AppUpdater _updater;
  final AppPreferencesRepository _preferences;

  Future<void> _onStarted(UpdateStarted event, Emitter<UpdateState> emit) async {
    switch (await _updater.check()) {
      case UpdateNone():
        return;
      case UpdateDownloaded():
        emit(const UpdateReady());
      case UpdateDownloading():
        if (await _updater.finishDownload() == UpdateDownload.done) {
          emit(const UpdateReady());
        }
      case UpdateOffered(:final int versionCode):
        await _offer(emit, versionCode);
    }
  }

  Future<void> _offer(Emitter<UpdateState> emit, int versionCode) async {
    final Option<int> declined = (await _preferences.declinedUpdate().run()).getOrElse((Failure _) => const Option<int>.none());
    if (declined == Option<int>.of(versionCode)) {
      return;
    }
    switch (await _updater.download()) {
      case UpdateDownload.done:
        emit(const UpdateReady());
      case UpdateDownload.declined:
        await _preferences.saveDeclinedUpdate(versionCode).run();
      case UpdateDownload.failed:
        return;
    }
  }

  // why: a second Restart tap while Play prepares the install must not ask Play twice.
  void _onInstallRequested(UpdateInstallRequested event, Emitter<UpdateState> emit) {
    if (state is! UpdateReady) {
      return;
    }
    emit(const UpdateIdle());
    _updater.install();
  }
}
