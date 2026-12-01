import 'package:equatable/equatable.dart';

/// Whether a downloaded update waits for a restart (D248).
sealed class UpdateState extends Equatable {
  const UpdateState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Nothing to show: no update, still downloading, declined, not a Play install, or *Restart*
/// was already tapped.
final class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

/// A new build is downloaded: show "A new version is ready." with *Restart*.
final class UpdateReady extends UpdateState {
  const UpdateReady();
}
