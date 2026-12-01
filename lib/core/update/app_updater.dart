import 'package:equatable/equatable.dart';

/// Google Play's in-app updates, behind an interface so tests use a fake (D199, D248).
///
/// Only a build installed from Play can be updated this way; anywhere else [check] answers
/// [UpdateNone].
abstract interface class AppUpdater {
  /// Asks Play whether a newer build is waiting.
  Future<UpdateCheck> check();

  /// Shows Play's own "Update available" dialog, then downloads in the background.
  ///
  /// Completes once the download has finished, the user said no, or it failed.
  Future<UpdateDownload> download();

  /// Waits for a download started on an earlier run to finish. Answers [UpdateDownload.done]
  /// or [UpdateDownload.failed], never [UpdateDownload.declined].
  Future<UpdateDownload> finishDownload();

  /// Installs the downloaded build and restarts the app. Play closes the app, so this never
  /// returns to a running screen.
  void install();
}

/// What [AppUpdater.check] found.
sealed class UpdateCheck extends Equatable {
  const UpdateCheck();

  @override
  List<Object?> get props => <Object?>[];
}

/// No update, or none this build can take (not installed from Play, or Play unreachable).
final class UpdateNone extends UpdateCheck {
  const UpdateNone();
}

/// Play has build [versionCode] and the user has not been asked to download it yet.
final class UpdateOffered extends UpdateCheck {
  const UpdateOffered(this.versionCode);

  final int versionCode;

  @override
  List<Object?> get props => <Object?>[versionCode];
}

/// A download the user accepted on an earlier run is still going.
final class UpdateDownloading extends UpdateCheck {
  const UpdateDownloading();
}

/// A build was downloaded earlier and only needs a restart.
final class UpdateDownloaded extends UpdateCheck {
  const UpdateDownloaded();
}

/// How [AppUpdater.download] ended.
enum UpdateDownload {
  /// Downloaded; [AppUpdater.install] restarts into it.
  done,

  /// The user tapped *No thanks* in Play's dialog.
  declined,

  /// Play could not start or finish the download.
  failed,
}
