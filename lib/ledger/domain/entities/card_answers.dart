import 'package:equatable/equatable.dart';

/// What the user said about one credit card bill they paid: whether they paid all of it, and whether it was
/// by the due day (SPEC BR-27, D250). Recorded only from the bill amount sheet; it never moves a number.
final class CardAnswers extends Equatable {
  const CardAnswers({required this.paidInFull, required this.onTime});

  /// True for *Paid it all*, false for *Paid part of it*.
  final bool paidInFull;

  /// True when it was entered by its due day, or the user said it was paid by then.
  final bool onTime;

  @override
  List<Object?> get props => <Object?>[paidInFull, onTime];
}
