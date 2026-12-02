import 'package:equatable/equatable.dart';

/// What the user does on the bill amount sheet (D123).
sealed class BillAmountEvent extends Equatable {
  const BillAmountEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// The sheet opened; load what was entered last time.
final class BillAmountLoadRequested extends BillAmountEvent {
  const BillAmountLoadRequested();
}

/// A digit key ([key] is '0'–'9' or '00').
final class BillAmountKeyPressed extends BillAmountEvent {
  const BillAmountKeyPressed(this.key);

  final String key;

  @override
  List<Object?> get props => <Object?>[key];
}

/// ⌫: drop the last digit.
final class BillAmountBackspacePressed extends BillAmountEvent {
  const BillAmountBackspacePressed();
}

/// A long-press on ⌫: clear the amount.
final class BillAmountCleared extends BillAmountEvent {
  const BillAmountCleared();
}

/// *Save*: enter the amount.
final class BillAmountSavePressed extends BillAmountEvent {
  const BillAmountSavePressed();
}

/// *Didn't go out this month*: skip the occurrence.
final class BillAmountSkipPressed extends BillAmountEvent {
  const BillAmountSkipPressed();
}

/// *Paid it all* ([paidInFull] true) or *Paid part of it* on a card bill: enter the amount with that answer, or ask
/// first whether it was paid by its due day when it is entered later (BR-27, FR-HO-8 AC-9, AC-10).
final class BillAmountPaidPressed extends BillAmountEvent {
  const BillAmountPaidPressed({required this.paidInFull});

  final bool paidInFull;

  @override
  List<Object?> get props => <Object?>[paidInFull];
}

/// *Yes, by {date}* ([onTime] true) or *No, after {date}* on the "Paid by" question: enter the card bill (AC-10).
final class BillAmountOnTimeAnswered extends BillAmountEvent {
  const BillAmountOnTimeAnswered({required this.onTime});

  final bool onTime;

  @override
  List<Object?> get props => <Object?>[onTime];
}

/// Back on the "Paid by" question: return to the keypad with nothing saved (AC-10, E202).
final class BillAmountOnTimeBackPressed extends BillAmountEvent {
  const BillAmountOnTimeBackPressed();
}
