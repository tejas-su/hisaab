import 'package:equatable/equatable.dart';

/// What happened on the *Got it back* keypad (FR-PO-6).
sealed class GotBackEvent extends Equatable {
  const GotBackEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// A digit key (`0`–`9` or `00`) was pressed.
final class GotBackKeyPressed extends GotBackEvent {
  const GotBackKeyPressed(this.key);

  final String key;

  @override
  List<Object?> get props => <Object?>[key];
}

/// ⌫ was pressed.
final class GotBackBackspacePressed extends GotBackEvent {
  const GotBackBackspacePressed();
}

/// ⌫ was held: the amount goes to ₹0.
final class GotBackCleared extends GotBackEvent {
  const GotBackCleared();
}

/// *All of it* was tapped: it fills what is owed, or clears it when that is already typed.
final class GotBackAllPressed extends GotBackEvent {
  const GotBackAllPressed();
}
