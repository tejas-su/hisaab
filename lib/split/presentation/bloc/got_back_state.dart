import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';

/// The *Got it back* keypad (FR-PO-6): the [rupees] typed so far, never above [owed] (E175).
final class GotBackState extends Equatable {
  const GotBackState({required this.owed, this.rupees = 0, this.rejections = 0});

  /// What the person still owes; the keypad's cap.
  final Money owed;

  /// The whole rupees typed.
  final int rupees;

  /// Counts refused keys, so the amount can shake each time.
  final int rejections;

  /// The typed amount.
  Money get typed => Money.fromMajor(rupees, currency: owed.currency);

  /// What still comes back after [typed]; ₹0 reads "All back".
  Money get left => owed - typed;

  /// True while the whole of [owed] is typed, so *All of it* shows as picked.
  bool get allSelected => typed == owed;

  /// Whether *Save* can record [typed]: at least ₹1.
  bool get canSave => rupees > 0;

  /// Returns a copy with the given fields replaced.
  GotBackState copyWith({int? rupees, int? rejections}) =>
      GotBackState(owed: owed, rupees: rupees ?? this.rupees, rejections: rejections ?? this.rejections);

  @override
  List<Object?> get props => <Object?>[owed, rupees, rejections];
}
