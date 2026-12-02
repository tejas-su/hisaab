import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../ledger/ledger.dart';

/// What the bill amount sheet shows (D123).
sealed class BillAmountState extends Equatable {
  const BillAmountState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Reading what was entered last time; the keypad waits.
final class BillAmountLoading extends BillAmountState {
  const BillAmountLoading();
}

/// The bill was entered or skipped; the sheet closes with [outcome].
final class BillAmountDone extends BillAmountState {
  const BillAmountDone(this.outcome);

  final BillAmountOutcome outcome;

  @override
  List<Object?> get props => <Object?>[outcome];
}

/// The keypad for [occurrence], prefilled with its estimate.
final class BillAmountEditing extends BillAmountState {
  const BillAmountEditing({
    required this.occurrence,
    required this.rupees,
    this.lastTime = const Option<Money>.none(),
    this.fresh = true,
    this.rejections = 0,
    this.saving = false,
    this.saveFailed = false,
    this.daysLate = 0,
    this.askingOnTime = const Option<bool>.none(),
  });

  final Occurrence occurrence;
  final int rupees;

  /// The amount entered last time; none before the first time, when the caption says what was
  /// guessed at setup instead.
  final Option<Money> lastTime;

  /// True while the prefilled estimate is untouched, so the first key replaces it.
  final bool fresh;

  /// Counts refused keys, so the amount can shake each time.
  final int rejections;
  final bool saving;
  final bool saveFailed;

  /// How many days after the occurrence's date it is being entered; 0 on or before it, or without a clock. A card
  /// bill asks "Paid by {date}?" only when this is above 0 (BR-27).
  final int daysLate;

  /// While the "Paid by {date}?" question shows, the key that was pressed (true for *Paid it all*); none on the
  /// keypad (FR-HO-8 AC-10).
  final Option<bool> askingOnTime;

  /// Returns a copy with the given fields replaced; [saveFailed] resets unless passed.
  BillAmountEditing copyWith({
    int? rupees,
    bool? fresh,
    int? rejections,
    bool? saving,
    bool saveFailed = false,
    Option<bool>? askingOnTime,
  }) =>
      BillAmountEditing(
        occurrence: occurrence,
        rupees: rupees ?? this.rupees,
        lastTime: lastTime,
        fresh: fresh ?? this.fresh,
        rejections: rejections ?? this.rejections,
        saving: saving ?? this.saving,
        saveFailed: saveFailed,
        daysLate: daysLate,
        askingOnTime: askingOnTime ?? this.askingOnTime,
      );

  @override
  List<Object?> get props => <Object?>[occurrence, rupees, lastTime, fresh, rejections, saving, saveFailed, daysLate, askingOnTime];
}
