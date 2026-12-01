import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/entry.dart';
import '../entities/entry_share.dart';
import '../failures/ledger_failures.dart';
import '../repository/ledger_repository.dart';
import '../repository/shares_repository.dart';
import '../split_maths.dart';

/// What to split: [entry] and the [shares] the people in it owe; empty clears the split.
///
/// [entry] names the entry by its id; the rules are checked against the entry as stored when the
/// split is saved, since it may have been edited or deleted since the sheet showed it.
final class SplitEntryParams extends Equatable {
  const SplitEntryParams({required this.entry, required this.shares});

  final Entry entry;
  final List<EntryShare> shares;

  @override
  List<Object?> get props => <Object?>[entry, shares];
}

/// Saves who an entry was paid for, after checking the split rules against the stored entry
/// (SPEC BR-25, spec 4.1).
final class SplitEntry implements UseCase<Unit, SplitEntryParams> {
  const SplitEntry({required this._ledger, required this._shares});

  final LedgerRepository _ledger;
  final SharesRepository _shares;

  /// Returns [Right] with [unit] once the shares replace the entry's old ones, or [Left] with
  /// `EntryNotFoundFailure` when the entry was deleted, `NotSplittableFailure` for an entry that
  /// can't be split, `InvalidSplitFailure` for more than 9 people, a share under ₹1 or shares
  /// above what the stored entry paid, or `DatabaseFailure`. Nothing is written on a [Left].
  @override
  TaskEither<Failure, Unit> call(SplitEntryParams params) => _ledger
      .byId(params.entry.id)
      .chainEither((Entry stored) => _check(stored, params.shares))
      .flatMap((Unit _) => _shares.setShares(params.entry.id, params.shares));

  static Either<Failure, Unit> _check(Entry entry, List<EntryShare> shares) {
    if (!entry.isSplittable) {
      return const Left<Failure, Unit>(NotSplittableFailure());
    }
    final Money paid = entry.paid;
    final Money one = Money.fromMajor(1, currency: paid.currency);
    if (shares.length > SplitMaths.maxPeople) {
      return const Left<Failure, Unit>(InvalidSplitFailure('More than 9 people'));
    }
    if (shares.any((EntryShare s) => s.amount < one)) {
      return const Left<Failure, Unit>(InvalidSplitFailure('A share under ₹1'));
    }
    final Money total = shares.fold(Money.zero, (Money sum, EntryShare s) => sum + s.amount);
    return total > paid
        ? const Left<Failure, Unit>(InvalidSplitFailure('More than was paid'))
        : const Right<Failure, Unit>(unit);
  }
}
