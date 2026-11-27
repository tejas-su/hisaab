import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/entry.dart';
import '../entities/entry_share.dart';
import '../failures/ledger_failures.dart';
import '../repository/shares_repository.dart';
import '../split_maths.dart';

/// What to split: [entry] and the [shares] the people in it owe; empty clears the split.
final class SplitEntryParams extends Equatable {
  const SplitEntryParams({required this.entry, required this.shares});

  final Entry entry;
  final List<EntryShare> shares;

  @override
  List<Object?> get props => <Object?>[entry, shares];
}

/// Saves who an entry was paid for, after checking the split rules (SPEC BR-25, spec 4.1).
final class SplitEntry implements UseCase<Unit, SplitEntryParams> {
  const SplitEntry({required this._shares});

  final SharesRepository _shares;

  /// Returns [Right] with [unit] once the shares replace the entry's old ones, or [Left] with
  /// `NotSplittableFailure` for an entry that can't be split, `InvalidSplitFailure` for more than
  /// 9 people, a share under ₹1 or shares above what was paid, or `DatabaseFailure`.
  @override
  TaskEither<Failure, Unit> call(SplitEntryParams params) => TaskEither<Failure, Unit>.fromEither(_check(params))
      .flatMap((Unit _) => _shares.setShares(params.entry.id, params.shares));

  static Either<Failure, Unit> _check(SplitEntryParams params) {
    if (!params.entry.isSplittable) {
      return const Left<Failure, Unit>(NotSplittableFailure());
    }
    final Money paid = params.entry.paid;
    final Money one = Money.fromMajor(1, currency: paid.currency);
    if (params.shares.length > SplitMaths.maxPeople) {
      return const Left<Failure, Unit>(InvalidSplitFailure('More than 9 people'));
    }
    if (params.shares.any((EntryShare s) => s.amount < one)) {
      return const Left<Failure, Unit>(InvalidSplitFailure('A share under ₹1'));
    }
    final Money total = params.shares.fold(Money.zero, (Money sum, EntryShare s) => sum + s.amount);
    return total > paid
        ? const Left<Failure, Unit>(InvalidSplitFailure('More than was paid'))
        : const Right<Failure, Unit>(unit);
  }
}
