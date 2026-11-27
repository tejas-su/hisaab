import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/usecases/use_case.dart';
import '../coming_back.dart';
import '../entities/owed_item.dart';
import '../entities/person_balance.dart';
import '../entities/write_off_outcome.dart';
import '../repository/shares_repository.dart';

typedef _ShareAmount = ({int entryId, int personId, Money amount});

/// *Won't pay*: takes what a person still owes off their shares, newest entry first, so those
/// entries' your part grows (SPEC BR-25, spec 4.3).
final class WriteOff implements UseCase<WriteOffOutcome, PersonBalance> {
  const WriteOff({required this._shares});

  final SharesRepository _shares;

  /// Returns [Right] with what was written off and the old share amounts for Undo, or [Left] with
  /// `DatabaseFailure` (nothing written).
  @override
  TaskEither<Failure, WriteOffOutcome> call(PersonBalance params) {
    final int personId = params.person.id;
    final List<_ShareAmount> changes = ComingBack.writeOff(params)
        .map((({int entryId, Money newAmount}) c) => (entryId: c.entryId, personId: personId, amount: c.newAmount))
        .toList();
    final List<_ShareAmount> previous = changes
        .map((_ShareAmount c) => (entryId: c.entryId, personId: personId, amount: _shareOf(params, c.entryId)))
        .toList();
    return _shares
        .setShareAmounts(changes)
        .map((Unit _) => WriteOffOutcome(person: params.person, amount: params.owed, previous: previous));
  }

  static Money _shareOf(PersonBalance balance, int entryId) =>
      balance.items.firstWhere((OwedItem i) => i.record.entryId == entryId).record.amount;
}
