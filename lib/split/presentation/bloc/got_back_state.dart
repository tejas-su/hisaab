import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';

/// The *Got it back* keypad (FR-PO-6): the [rupees] typed so far, never above [owed] (E175).
final class GotBackState extends Equatable {
  const GotBackState({required this.owed, this.rupees = 0, this.rejections = 0, this.replaceNext = false});

  /// The keypad as it opens: prefilled with all of [owed], so the first key replaces it (FR-AD-8).
  GotBackState.prefilled({required this.owed}) : rupees = owed.floorMajor, rejections = 0, replaceNext = true;

  /// What the person still owes; the keypad's cap.
  final Money owed;

  /// The whole rupees typed.
  final int rupees;

  /// Counts refused keys, so the amount can shake each time.
  final int rejections;

  /// The amount was filled for the user (on open or by *All of it*), so the first digit replaces
  /// it instead of adding (FR-AD-8).
  final bool replaceNext;

  /// The typed amount.
  Money get typed => Money.fromMajor(rupees, currency: owed.currency);

  /// What still comes back after [typed]; ₹0 reads "All back".
  Money get left => owed - typed;

  /// True while the whole of [owed] is typed, so *All of it* shows as picked.
  bool get allSelected => typed == owed;

  /// Whether *Save* can record [typed]: at least ₹1.
  bool get canSave => rupees > 0;

  /// Returns a copy with the given fields replaced.
  GotBackState copyWith({int? rupees, int? rejections, bool? replaceNext}) => GotBackState(
    owed: owed,
    rupees: rupees ?? this.rupees,
    rejections: rejections ?? this.rejections,
    replaceNext: replaceNext ?? this.replaceNext,
  );

  @override
  List<Object?> get props => <Object?>[owed, rupees, rejections, replaceNext];
}
