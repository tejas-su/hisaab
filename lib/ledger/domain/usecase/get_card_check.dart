import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/time/clock.dart';
import '../../../core/usecases/use_case.dart';
import '../card_check.dart';
import '../entities/entry.dart';
import '../entities/recurring_rule.dart';
import '../repository/ledger_repository.dart';
import 'get_last_bill_amount.dart';

/// Reads how a credit card bill is going, for its bill sheet (SPEC BR-27, FR-SE-1 AC-C1).
final class GetCardCheck implements UseCase<Option<CardCheck>, RecurringRule> {
  const GetCardCheck({required this._ledger, required this._clock});

  final LedgerRepository _ledger;
  final Clock _clock;

  /// Returns [Right] with the check of card bill [params] from its payments of the last
  /// [GetLastBillAmount.lookbackDays] days, [None] when none of them has answers, or [Left] with
  /// `DatabaseFailure` when the entries can't be read.
  @override
  TaskEither<Failure, Option<CardCheck>> call(RecurringRule params) => _ledger
      .entriesBetween(_clock.today().addDays(-GetLastBillAmount.lookbackDays), _clock.today())
      .map((List<Entry> entries) => CardCheck.of(card: params, entries: entries));
}
