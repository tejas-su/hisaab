import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';

/// Money a person gave back to the user (BR-25).
final class Payback extends Equatable {
  const Payback({required this.id, required this.personId, required this.amount, required this.date});

  final int id;
  final int personId;

  /// Always above zero.
  final Money amount;
  final CalendarDate date;

  @override
  List<Object?> get props => <Object?>[id, personId, amount, date];
}
