import 'package:equatable/equatable.dart';

/// What drives the in-app update (D248).
sealed class UpdateEvent extends Equatable {
  const UpdateEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// The app opened past onboarding: ask Play for a newer build.
final class UpdateStarted extends UpdateEvent {
  const UpdateStarted();
}

/// The user tapped *Restart* on the "A new version is ready." notice.
final class UpdateInstallRequested extends UpdateEvent {
  const UpdateInstallRequested();
}
