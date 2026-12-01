import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/app/bloc/update_bloc.dart';
import 'package:hisaab/app/bloc/update_event.dart';
import 'package:hisaab/app/bloc/update_state.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/update/app_updater.dart';

import '../../helpers/bloc_dispatch.dart';
import '../../helpers/fakes/fake_app_preferences_repository.dart';
import '../../helpers/fakes/fake_app_updater.dart';

void main() {
  late FakeAppUpdater updater;
  late FakeAppPreferencesRepository preferences;
  late UpdateBloc bloc;

  setUp(() {
    updater = FakeAppUpdater();
    preferences = FakeAppPreferencesRepository(done: true);
  });

  UpdateBloc build() {
    bloc = UpdateBloc(updater: updater, preferences: preferences);
    addTearDown(bloc.close);
    return bloc;
  }

  group('UpdateBloc', () {
    test('starts idle', () {
      expect(build().state, const UpdateIdle());
    });

    test('stays idle and downloads nothing when Play has no update', () async {
      await build().dispatch(const UpdateStarted());

      expect(bloc.state, const UpdateIdle());
      expect(updater.downloads, 0);
    });

    test('is ready at once when a build was downloaded earlier', () async {
      updater.found = const UpdateDownloaded();

      await build().dispatch(const UpdateStarted());

      expect(bloc.state, const UpdateReady());
      expect(updater.downloads, 0);
    });

    test('downloads an offered build and is ready when it is done', () async {
      updater.found = const UpdateOffered(5);

      await build().dispatch(const UpdateStarted());

      expect(updater.downloads, 1);
      expect(bloc.state, const UpdateReady());
    });

    test('remembers a No thanks for that build and stays idle', () async {
      updater
        ..found = const UpdateOffered(5)
        ..downloadResult = UpdateDownload.declined;

      await build().dispatch(const UpdateStarted());

      expect(bloc.state, const UpdateIdle());
      expect(preferences.declined, const Option<int>.of(5));
    });

    test('does not ask again for a build that was declined', () async {
      updater.found = const UpdateOffered(5);
      preferences.declined = const Option<int>.of(5);

      await build().dispatch(const UpdateStarted());

      expect(updater.downloads, 0);
      expect(bloc.state, const UpdateIdle());
    });

    test('asks again for a newer build than the one declined', () async {
      updater.found = const UpdateOffered(6);
      preferences.declined = const Option<int>.of(5);

      await build().dispatch(const UpdateStarted());

      expect(updater.downloads, 1);
      expect(bloc.state, const UpdateReady());
    });

    test('stays idle and remembers nothing when the download fails', () async {
      updater
        ..found = const UpdateOffered(5)
        ..downloadResult = UpdateDownload.failed;

      await build().dispatch(const UpdateStarted());

      expect(bloc.state, const UpdateIdle());
      expect(preferences.declined, const Option<int>.none());
    });

    test('still offers the build when the declined build cannot be read', () async {
      updater.found = const UpdateOffered(5);
      preferences.failure = DatabaseFailure('read failed');

      await build().dispatch(const UpdateStarted());

      expect(updater.downloads, 1);
      expect(bloc.state, const UpdateReady());
    });

    test('a second start while Play is still downloading is dropped', () async {
      updater
        ..found = const UpdateOffered(5)
        ..downloadGate = Completer<void>();
      build()
        ..add(const UpdateStarted())
        ..add(const UpdateStarted());
      await pumpEventQueue();

      updater.downloadGate!.complete();
      await pumpEventQueue();

      expect(updater.checks, 1);
      expect(updater.downloads, 1);
    });

    test('waits for a download still running from an earlier start, then is ready', () async {
      updater.found = const UpdateDownloading();

      await build().dispatch(const UpdateStarted());

      expect(updater.finishes, 1);
      expect(updater.downloads, 0);
      expect(bloc.state, const UpdateReady());
    });

    test('stays idle when a download from an earlier start fails', () async {
      updater
        ..found = const UpdateDownloading()
        ..finishResult = UpdateDownload.failed;

      await build().dispatch(const UpdateStarted());

      expect(bloc.state, const UpdateIdle());
      expect(preferences.declined, const Option<int>.none());
    });

    test('Restart installs the downloaded build and the notice is spent', () async {
      updater.found = const UpdateDownloaded();
      await build().dispatch(const UpdateStarted());

      await bloc.dispatch(const UpdateInstallRequested());

      expect(updater.installs, 1);
      expect(bloc.state, const UpdateIdle());
    });

    test('a second Restart tap asks Play only once', () async {
      updater.found = const UpdateDownloaded();
      await build().dispatch(const UpdateStarted());

      bloc
        ..add(const UpdateInstallRequested())
        ..add(const UpdateInstallRequested());
      await pumpEventQueue();

      expect(updater.installs, 1);
    });

    test('Restart does nothing while no build is ready', () async {
      await build().dispatch(const UpdateInstallRequested());

      expect(updater.installs, 0);
    });
  });
}
