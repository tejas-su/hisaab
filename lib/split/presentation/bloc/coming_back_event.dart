import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../ledger/ledger.dart';

/// What happened on *Coming back* or its sheets (FR-PO-5, FR-PO-6).
sealed class ComingBackEvent extends Equatable {
  const ComingBackEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// The page opened, *Try again* was tapped, or the ledger changed: read who owes what.
final class ComingBackLoadRequested extends ComingBackEvent {
  const ComingBackLoadRequested();
}

/// A *Got it back* or *Won't pay* sheet opened: an earlier failed save's line no longer applies.
final class ComingBackSheetOpened extends ComingBackEvent {
  const ComingBackSheetOpened();
}

/// *Save* on the *Got it back* keypad: the person behind [balance] gave back [amount].
final class ComingBackGiven extends ComingBackEvent {
  const ComingBackGiven(this.balance, this.amount);

  final PersonBalance balance;
  final Money amount;

  @override
  List<Object?> get props => <Object?>[balance, amount];
}

/// Undo on "Got ₹1,000 from Rahul": [payback] is taken back (E179).
final class ComingBackGiveUndone extends ComingBackEvent {
  const ComingBackGiveUndone(this.payback);

  final Payback payback;

  @override
  List<Object?> get props => <Object?>[payback];
}

/// *Count it as mine* on *Won't pay*: what the person behind [balance] owes becomes the user's spending.
final class ComingBackWrittenOff extends ComingBackEvent {
  const ComingBackWrittenOff(this.balance);

  final PersonBalance balance;

  @override
  List<Object?> get props => <Object?>[balance];
}

/// *Save* on the rename sheet: [person] is now called [name], as typed (FR-PO-6, D247).
final class ComingBackRenamed extends ComingBackEvent {
  const ComingBackRenamed(this.person, this.name);

  final Person person;
  final String name;

  @override
  List<Object?> get props => <Object?>[person, name];
}

/// Undo on "₹1,500 counted as yours": the shares in [outcome] get their old amounts back (E179).
final class ComingBackWriteOffUndone extends ComingBackEvent {
  const ComingBackWriteOffUndone(this.outcome);

  final WriteOffOutcome outcome;

  @override
  List<Object?> get props => <Object?>[outcome];
}
