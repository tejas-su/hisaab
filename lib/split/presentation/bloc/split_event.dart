import 'package:equatable/equatable.dart';

/// What happened on the split sheet (FR-PO-3).
sealed class SplitEvent extends Equatable {
  const SplitEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// The sheet opened; read the people for the name chips.
final class SplitStarted extends SplitEvent {
  const SplitStarted();
}

/// A name chip was tapped: pick the person, or remove them when picked.
final class SplitPersonToggled extends SplitEvent {
  const SplitPersonToggled(this.personId);

  final int personId;

  @override
  List<Object?> get props => <Object?>[personId];
}

/// A name was typed in the *+ Name* field and submitted.
final class SplitNameAdded extends SplitEvent {
  const SplitNameAdded(this.name);

  final String name;

  @override
  List<Object?> get props => <Object?>[name];
}

/// A picked person's amount was tapped, to type their share.
final class SplitAmountOpened extends SplitEvent {
  const SplitAmountOpened(this.personId);

  final int personId;

  @override
  List<Object?> get props => <Object?>[personId];
}

/// The share being typed was tapped again, or Back was pressed: the chips come back.
final class SplitAmountClosed extends SplitEvent {
  const SplitAmountClosed();
}

/// A digit key (`0`–`9` or `00`) was pressed on the share keypad.
final class SplitKeyPressed extends SplitEvent {
  const SplitKeyPressed(this.key);

  final String key;

  @override
  List<Object?> get props => <Object?>[key];
}

/// ⌫ was pressed on the share keypad.
final class SplitBackspacePressed extends SplitEvent {
  const SplitBackspacePressed();
}

/// *Done* was pressed: save the split, or clear it when nobody is picked.
final class SplitDonePressed extends SplitEvent {
  const SplitDonePressed();
}

/// ⌫ was held on the share keypad: the share goes to ₹0.
final class SplitShareCleared extends SplitEvent {
  const SplitShareCleared();
}
