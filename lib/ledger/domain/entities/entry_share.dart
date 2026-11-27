import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';

/// What one person owes for an entry the user paid for others (BR-25).
final class EntryShare extends Equatable {
  const EntryShare({required this.personId, required this.amount});

  final int personId;

  /// Always above zero.
  final Money amount;

  @override
  List<Object?> get props => <Object?>[personId, amount];
}
