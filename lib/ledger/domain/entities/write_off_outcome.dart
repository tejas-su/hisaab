import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import 'person.dart';

/// What *Won't pay* wrote off for a person, kept so Undo can put it back exactly (BR-25, E179).
final class WriteOffOutcome extends Equatable {
  const WriteOffOutcome({required this.person, required this.amount, required this.previous});

  final Person person;

  /// The balance written off: what the person still owed.
  final Money amount;

  /// The changed shares with the amounts they had before, for Undo.
  final List<({int entryId, int personId, Money amount})> previous;

  @override
  List<Object?> get props => <Object?>[person, amount, previous];
}
