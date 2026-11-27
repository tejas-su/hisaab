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
/// [notice] is the snackbar a save just earned, with its Undo; [failed] says the last save or undo
/// didn't land, so "Couldn't save. Try again." shows.
final class ComingBackReady extends ComingBackState {
  const ComingBackReady({
    required this.balances,
    required this.total,
    this.notice = const Option<ComingBackNotice>.none(),
    this.failed = false,
  });

  final List<PersonBalance> balances;
  final Money total;
  final Option<ComingBackNotice> notice;
  final bool failed;

  @override
  List<Object?> get props => <Object?>[balances, total, notice, failed];
}

/// The read failed; the page offers *Try again*.
final class ComingBackFailed extends ComingBackState {
  const ComingBackFailed();
}

/// A save on *Coming back* that the page confirms with an Undo snackbar.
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

/// "₹1,500 counted as yours": [outcome] was written off.
final class WrittenOffNotice extends ComingBackNotice {
  const WrittenOffNotice(this.outcome);

  final WriteOffOutcome outcome;

  @override
  List<Object?> get props => <Object?>[outcome];
}
