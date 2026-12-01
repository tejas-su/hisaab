import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/entry.dart';
import '../entities/entry_share.dart';
import '../entities/write_off_outcome.dart';
import '../failures/ledger_failures.dart';
import '../repository/ledger_repository.dart';
import '../repository/shares_repository.dart';

typedef _ShareAmount = ({int entryId, int personId, Money amount});

/// Undoes *Won't pay* by putting the old share amounts back (SPEC BR-25, E179).
///
/// Each entry is checked as stored now, since it may have changed in the Undo window: an entry
/// deleted since is skipped, and so is one whose old shares, put back beside its other people's
/// current ones, would come to more than it now paid (it was edited down). That entry keeps the
/// written-off amounts, so its your part never goes below ₹0; every other entry is put back.
final class UndoWriteOff implements UseCase<Unit, WriteOffOutcome> {
  const UndoWriteOff({required this._ledger, required this._shares});

  final LedgerRepository _ledger;
  final SharesRepository _shares;

  /// Returns [Right] with [unit] once every entry that still fits has its old shares (nothing is
  /// written when none does), or [Left] with `DatabaseFailure` or `InvalidDataFailure` (nothing
  /// written).
  @override
  TaskEither<Failure, Unit> call(WriteOffOutcome params) => TaskEither.traverseListSeq(
    params.previous.map((_ShareAmount s) => s.entryId).toSet().toList(),
    (int entryId) => _restorable(entryId, params.previous.where((_ShareAmount s) => s.entryId == entryId).toList()),
  ).flatMap((List<List<_ShareAmount>> kept) => _write(kept.expand((List<_ShareAmount> s) => s).toList()));

  /// [previous] when entry [entryId] still exists and they fit its paid amount; empty otherwise.
  TaskEither<Failure, List<_ShareAmount>> _restorable(int entryId, List<_ShareAmount> previous) => _ledger
      .byId(entryId)
      .map((Entry entry) => _fits(entry, previous) ? previous : const <_ShareAmount>[])
      .orElse(
        (Failure failure) => failure is EntryNotFoundFailure
            ? TaskEither<Failure, List<_ShareAmount>>.right(const <_ShareAmount>[])
            : TaskEither<Failure, List<_ShareAmount>>.left(failure),
      );

  static bool _fits(Entry entry, List<_ShareAmount> previous) {
    final Set<int> restored = previous.map((_ShareAmount s) => s.personId).toSet();
    final Money others = entry.shares
        .where((EntryShare s) => !restored.contains(s.personId))
        .fold(Money.zero, (Money sum, EntryShare s) => sum + s.amount);
    final Money back = previous.fold(Money.zero, (Money sum, _ShareAmount s) => sum + s.amount);
    return !(others + back > entry.paid);
  }

  TaskEither<Failure, Unit> _write(List<_ShareAmount> changes) =>
      changes.isEmpty ? TaskEither<Failure, Unit>.right(unit) : _shares.setShareAmounts(changes);
}
