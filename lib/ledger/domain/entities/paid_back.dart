import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';

/// Money a person paid back on [date] (BR-25). Never income; it only lowers what is still owed.
final class PaidBack extends Equatable {
  const PaidBack({required this.date, required this.amount});

  final CalendarDate date;

  /// Always above zero.
  final Money amount;

  @override
  List<Object?> get props => <Object?>[date, amount];
}
