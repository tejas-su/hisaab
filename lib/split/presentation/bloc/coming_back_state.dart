import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../ledger/ledger.dart';

/// What *Coming back* shows (FR-PO-5).
sealed class ComingBackState extends Equatable {
  const ComingBackState();

  /// The notice a ready list carries; null otherwise.
  ComingBackNotice? get noticeShown => switch (this) {
    ComingBackReady(:final Option<ComingBackNotice> notice) => notice.toNullable(),
    ComingBackLoading() || ComingBackFailed() => null,
  };

  @override
  List<Object?> get props => <Object?>[];
}

/// Reading who owes what.
final class ComingBackLoading extends ComingBackState {
  const ComingBackLoading();
}

/// The [balances], largest first, and their [total]; empty when nobody owes anything.
///
/// [notice] is what a save just earned; [failed] says the last save or undo didn't land, so
/// "Couldn't save. Try again." shows; [nameTaken] says the last rename was refused because
/// someone else has that name (E199).
final class ComingBackReady extends ComingBackState {
  const ComingBackReady({
    required this.balances,
    required this.total,
    this.notice = const Option<ComingBackNotice>.none(),
    this.failed = false,
    this.nameTaken = false,
  });

  final List<PersonBalance> balances;
  final Money total;
  final Option<ComingBackNotice> notice;
  final bool failed;
  final bool nameTaken;

  @override
  List<Object?> get props => <Object?>[balances, total, notice, failed, nameTaken];
}

/// The read failed; the page offers *Try again*.
final class ComingBackFailed extends ComingBackState {
  const ComingBackFailed();
}

/// A save on *Coming back*: the sheet that made it closes, and the page confirms a payback or a
/// write-off with an Undo snackbar.
sealed class ComingBackNotice extends Equatable {
  const ComingBackNotice();
}

/// "Got ₹1,000 from Rahul": [payback] was recorded from [name].
final class GotNotice extends ComingBackNotice {
  const GotNotice(this.payback, this.name);

  final Payback payback;
  final String name;

  @override
  List<Object?> get props => <Object?>[payback, name];
}

/// A person was renamed to [name]; the new name in the list is the confirmation, so no snackbar.
final class RenamedNotice extends ComingBackNotice {
  const RenamedNotice(this.name);

  final String name;

  @override
  List<Object?> get props => <Object?>[name];
}

/// "₹1,500 counted as yours": [outcome] was written off.
final class WrittenOffNotice extends ComingBackNotice {
  const WrittenOffNotice(this.outcome);

  final WriteOffOutcome outcome;

  @override
  List<Object?> get props => <Object?>[outcome];
}
