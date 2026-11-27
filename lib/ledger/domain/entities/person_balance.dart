import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import 'owed_item.dart';
import 'person.dart';

/// What one person still owes the user, with the items behind it (BR-25).
final class PersonBalance extends Equatable {
  const PersonBalance({required this.person, required this.owed, required this.items, required this.since});

  final Person person;

  /// Always above zero; people who owe nothing have no balance.
  final Money owed;

  /// Oldest first, cleared ones included.
  final List<OwedItem> items;

  /// The date of the oldest item still owed.
  final CalendarDate since;

  @override
  List<Object?> get props => <Object?>[person, owed, items, since];
}
