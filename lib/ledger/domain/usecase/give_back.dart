import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/clock.dart';
import '../../../core/usecases/use_case.dart';
import '../entities/payback.dart';
import '../entities/person_balance.dart';
import '../failures/ledger_failures.dart';
import '../repository/shares_repository.dart';

/// What *Got it back* records: [amount] from the person behind [balance].
final class GiveBackParams extends Equatable {
  const GiveBackParams({required this.balance, required this.amount});

  final PersonBalance balance;

  /// From ₹1 up to [PersonBalance.owed].
  final Money amount;

  @override
  List<Object?> get props => <Object?>[balance, amount];
}

/// Records money a person gave back today; it adds to the pool's *got back* (SPEC BR-25, spec 4.3).
final class GiveBack implements UseCase<Payback, GiveBackParams> {
  const GiveBack({required this._shares, required this._clock});

  final SharesRepository _shares;
  final Clock _clock;

  /// Returns [Right] with the new payback, dated today, or [Left] with `InvalidAmountFailure` for an
  /// amount under ₹1 or above what the person owes (E175), or `DatabaseFailure`.
  @override
  TaskEither<Failure, Payback> call(GiveBackParams params) {
    final Money one = Money.fromMajor(1, currency: params.amount.currency);
    if (params.amount < one || params.amount > params.balance.owed) {
      return TaskEither<Failure, Payback>.left(const InvalidAmountFailure('From ₹1 up to what is owed'));
    }
    return _shares.addPayback(params.balance.person.id, params.amount, _clock.today());
  }
}
