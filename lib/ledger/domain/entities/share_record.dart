import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';

/// One person's share of an entry, with the entry's facts the person sheet shows.
final class ShareRecord extends Equatable {
  const ShareRecord({
    required this.entryId,
    required this.personId,
    required this.amount,
    required this.date,
    required this.categoryId,
    this.note,
  });

  final int entryId;
  final int personId;
  final Money amount;
  final DateTime date;
  final int categoryId;
  final String? note;

  @override
  List<Object?> get props => <Object?>[entryId, personId, amount, date, categoryId, note];
}
