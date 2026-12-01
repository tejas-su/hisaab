import 'dart:async';

import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';

import '../logging/app_logger.dart';
import 'app_updater.dart';

/// [AppUpdater] over Google Play's flexible in-app update flow (D199, D248).
///
/// Play throws on a build it did not install (debug, sideloaded); that reads as [UpdateNone].
/// Any error from the plugin is logged and read as no update, so a check can never break a start.
final class PlayAppUpdater implements AppUpdater {
  const PlayAppUpdater();

  @override
  Future<UpdateCheck> check() async {
    // why: the plugin also throws non-platform errors (an unknown Play value, a missing plugin);
    // an update is never worth failing a start for.
    try {
      return _read(await InAppUpdate.checkForUpdate());
    } on Object catch (error) {
      _logFailure('update.check_failed', error);
      return const UpdateNone();
    }
  }

  static UpdateCheck _read(AppUpdateInfo info) {
    if (info.installStatus == InstallStatus.downloaded) {
      return const UpdateDownloaded();
    }
    if (info.updateAvailability == UpdateAvailability.developerTriggeredUpdateInProgress ||
        info.installStatus == InstallStatus.pending ||
        info.installStatus == InstallStatus.downloading) {
      return const UpdateDownloading();
    }
    final bool offered = info.updateAvailability == UpdateAvailability.updateAvailable && info.flexibleUpdateAllowed;
    final int? versionCode = info.availableVersionCode;
    return offered && versionCode != null ? UpdateOffered(versionCode) : const UpdateNone();
  }

  // why: in in_app_update 5.x the flexible call only completes once Play reports DOWNLOADED
  // (or an error), not when the user accepts the dialog, so `success` here means downloaded.
  @override
  Future<UpdateDownload> download() async {
    try {
      return switch (await InAppUpdate.startFlexibleUpdate()) {
        AppUpdateResult.success => UpdateDownload.done,
        AppUpdateResult.userDeniedUpdate => UpdateDownload.declined,
        AppUpdateResult.inAppUpdateFailed => UpdateDownload.failed,
      };
    } on Object catch (error) {
      _logFailure('update.download_failed', error);
      return UpdateDownload.failed;
    }
  }

  @override
  Future<UpdateDownload> finishDownload() async {
    final Completer<UpdateDownload> ended = Completer<UpdateDownload>();
    void end(UpdateDownload result) {
      if (!ended.isCompleted) {
        ended.complete(result);
      }
    }

    final StreamSubscription<InstallStatus> statuses = InAppUpdate.installUpdateListener.listen(
      (InstallStatus status) {
        if (_endOf(status) case final UpdateDownload result) {
          end(result);
        }
      },
      onError: (Object error) {
        _logFailure('update.download_failed', error);
        end(UpdateDownload.failed);
      },
      onDone: () => end(UpdateDownload.failed),
    );
    // why: Play sends each status once; one that came before the listener started is read here.
    switch (await check()) {
      case UpdateDownloaded():
        end(UpdateDownload.done);
      case UpdateDownloading():
        break;
      case UpdateNone() || UpdateOffered():
        end(UpdateDownload.failed);
    }
    try {
      return await ended.future;
    } finally {
      await statuses.cancel();
    }
  }

  static UpdateDownload? _endOf(InstallStatus status) => switch (status) {
        InstallStatus.downloaded => UpdateDownload.done,
        InstallStatus.failed || InstallStatus.canceled => UpdateDownload.failed,
        _ => null,
      };

  static void _logFailure(String tag, Object error) => AppLogger.log(
        tag: tag,
        data: <String, Object?>{'error': error is PlatformException ? error.code : error.runtimeType.toString()},
      );

  // why: the plugin never answers this call; Play kills the app to install, so nothing awaits it.
  @override
  void install() => unawaited(
        InAppUpdate.completeFlexibleUpdate().then<void>(
          (void _) {},
          onError: (Object error) => _logFailure('update.install_failed', error),
        ),
      );
}
