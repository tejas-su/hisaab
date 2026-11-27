import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import 'share_record.dart';

/// A share and how much of it is still owed after paybacks are applied oldest first.
final class OwedItem extends Equatable {
  const OwedItem({required this.record, required this.outstanding});

  final ShareRecord record;

  /// Between zero and the share's amount; zero means cleared.
  final Money outstanding;

  @override
  List<Object?> get props => <Object?>[record, outstanding];
}
