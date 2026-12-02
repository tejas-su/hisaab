import 'package:hisaab/app/bloc/launch_state.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('launch states compare by their fields', () {
    expect(const LaunchLoading().props, isEmpty);
    expect(const LaunchReady(assemble: true).props, <Object?>[true]);
    final Failure failure = DatabaseFailure('locked');
    expect(LaunchFailed(failure).props, <Object?>[failure]);
    expect(LaunchFailed(failure), LaunchFailed(failure));
  });

  test('onboarding after a damaged database differs from a plain fresh start (D249)', () {
    expect(const LaunchNeedsOnboarding(startedFresh: true).props, <Object?>[true]);
    expect(const LaunchNeedsOnboarding(), isNot(const LaunchNeedsOnboarding(startedFresh: true)));
  });
}
