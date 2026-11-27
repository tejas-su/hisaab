import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/usecases/use_case.dart';
import '../coming_back.dart';
import '../entities/payback.dart';
import '../entities/person.dart';
import '../entities/person_balance.dart';
import '../entities/share_record.dart';
import '../repository/shares_repository.dart';

/// Reads who still owes the user money, for *Coming back* (SPEC BR-25, spec 4.3).
final class GetComingBack implements UseCase<List<PersonBalance>, NoParams> {
  const GetComingBack({required this._shares});

  final SharesRepository _shares;

  /// Returns [Right] with the balances, largest first and empty when nobody owes anything, or
  /// [Left] with `DatabaseFailure` or `InvalidDataFailure`.
  @override
  TaskEither<Failure, List<PersonBalance>> call(NoParams params) => _shares.people().flatMap(
        (List<Person> people) => _shares.shareRecords().flatMap(
              (List<ShareRecord> records) => _shares
                  .paybacks()
                  .map((List<Payback> paybacks) => ComingBack.balances(people, records, paybacks)),
            ),
      );
}
